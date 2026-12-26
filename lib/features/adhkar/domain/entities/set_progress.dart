import 'package:equatable/equatable.dart';

import 'adhkar_category.dart';
import 'dhikr.dart';

enum CountStep { none, counted, tenth, last }

class SetProgress extends Equatable {
  const SetProgress({
    required this.touchedAt,
    this.currentId,
    this.counts = const {},
    this.finishedAt,
  });

  final DateTime touchedAt;
  final String? currentId;
  final Map<String, int> counts;
  final DateTime? finishedAt;

  static const _keep = Duration(hours: 12);
  static const _keepAfterPrayer = Duration(hours: 1);

  int countOf(Dhikr dhikr) => (counts[dhikr.id] ?? 0).clamp(0, dhikr.count);

  bool isComplete(Dhikr dhikr) => countOf(dhikr) == dhikr.count;

  (SetProgress, CountStep) count(Dhikr dhikr, DateTime now) {
    if (isComplete(dhikr)) return (this, CountStep.none);
    final next = countOf(dhikr) + 1;
    return (
      _with(dhikr, now, count: next),
      next == dhikr.count
          ? CountStep.last
          : next % 10 == 0
          ? CountStep.tenth
          : CountStep.counted,
    );
  }

  SetProgress undo(Dhikr dhikr, DateTime now) {
    final done = countOf(dhikr);
    if (done == 0) return this;
    return _with(dhikr, now, count: done - 1);
  }

  SetProgress moveTo(Dhikr dhikr, DateTime now) => _with(dhikr, now);

  SetProgress finish(DateTime now) => finishedAt != null
      ? this
      : SetProgress(
          touchedAt: now,
          currentId: currentId,
          counts: counts,
          finishedAt: now,
        );

  SetProgress _with(Dhikr dhikr, DateTime now, {int? count}) => SetProgress(
    touchedAt: now,
    currentId: dhikr.id,
    counts: count == null ? counts : {...counts, dhikr.id: count},
    finishedAt: count == null ? finishedAt : null,
  );

  int? firstIncompleteIn(List<Dhikr> items) {
    final index = items.indexWhere((dhikr) => !isComplete(dhikr));
    return index < 0 ? null : index;
  }

  List<Dhikr> leftIn(List<Dhikr> items) => [
    if (!endsSet(items))
      for (final dhikr in items)
        if (!isComplete(dhikr)) dhikr,
  ];

  int positionIn(List<Dhikr> items) {
    final index = items.indexWhere((dhikr) => dhikr.id == currentId);
    return index < 0 ? firstIncompleteIn(items) ?? 0 : index;
  }

  bool isCountedIn(List<Dhikr> items) =>
      items.any((dhikr) => countOf(dhikr) > 0);

  bool endsSet(List<Dhikr> items) =>
      finishedAt != null ||
      !isCountedIn(items) ||
      firstIncompleteIn(items) == null;

  bool isFresh(AdhkarCategoryId id, DateTime now) {
    final keep = id == AdhkarCategoryId.afterPrayer && finishedAt == null
        ? _keepAfterPrayer
        : _keep;
    return now.difference(finishedAt ?? touchedAt).abs() < keep;
  }

  @override
  List<Object?> get props => [touchedAt, currentId, counts, finishedAt];
}

sealed class SetStatus extends Equatable {
  const SetStatus();

  factory SetStatus.of(
    AdhkarCategory category,
    SetProgress? progress, {
    required DateTime now,
    DateTime? lastPrayerAt,
  }) {
    if (progress == null || !progress.isFresh(category.id, now)) {
      return const SetUntouched();
    }
    if (category.id == AdhkarCategoryId.afterPrayer) {
      final since = lastPrayerAt ?? now.subtract(SetProgress._keepAfterPrayer);
      final last = progress.finishedAt ?? progress.touchedAt;
      if (last.isBefore(since)) return const SetUntouched();
    }
    if (progress.finishedAt != null) return const SetFinished();
    final position = progress.positionIn(category.items);
    if (position == 0 && !progress.isCountedIn(category.items)) {
      return const SetUntouched();
    }
    return SetInProgress(position + 1, category.items.length);
  }

  @override
  List<Object?> get props => const [];
}

final class SetUntouched extends SetStatus {
  const SetUntouched();
}

final class SetInProgress extends SetStatus {
  const SetInProgress(this.position, this.total);

  final int position;
  final int total;

  @override
  List<Object?> get props => [position, total];
}

final class SetFinished extends SetStatus {
  const SetFinished();
}
