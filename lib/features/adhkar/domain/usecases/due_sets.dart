import '../../../../core/prayer/prayer_moment.dart';
import '../entities/adhkar_category.dart';
import '../entities/adhkar_moment.dart';
import '../entities/dhikr.dart';
import '../entities/set_progress.dart';

class DueSet {
  const DueSet({required this.category, required this.isDue, this.position});

  final AdhkarCategory category;
  final bool isDue;
  final int? position;

  AdhkarCategoryId get id => category.id;
  LocalizedText get title => category.title;
  int get total => category.items.length;
}

List<DueSet> dueSets(
  List<AdhkarCategory> categories,
  Map<AdhkarCategoryId, SetProgress> progress,
  PrayerMoment? moment, {
  int limit = 2,
}) {
  if (moment == null) return const [];
  final adhkar = AdhkarMoment.of(moment);
  final due = adhkar.dueNow;
  final byId = {for (final category in categories) category.id: category};
  final sets = <DueSet>[];
  for (final id in {
    ...due,
    ...AdhkarCategoryId.values.where((id) => id.isTimed),
  }) {
    final category = byId[id];
    if (category == null) continue;
    final status = SetStatus.of(
      category,
      progress[id],
      now: moment.now,
      lastPrayerAt: adhkar.lastPrayerAt,
    );
    final position = switch (status) {
      SetInProgress(:final position) => position,
      SetUntouched() || SetFinished() => null,
    };
    final isDue = due.contains(id);
    if (status is SetFinished || !isDue && position == null) continue;
    sets.add(DueSet(category: category, isDue: isDue, position: position));
  }
  return sets.take(limit).toList();
}

bool mayHaveDueSets(
  Map<AdhkarCategoryId, SetProgress> progress,
  PrayerMoment? moment,
) {
  if (moment == null) return false;
  final adhkar = AdhkarMoment.of(moment);
  bool isDone(AdhkarCategoryId id) {
    final finishedAt = progress[id]?.finishedAt;
    if (finishedAt == null || !progress[id]!.isFresh(id, moment.now)) {
      return false;
    }
    return id != AdhkarCategoryId.afterPrayer ||
        !finishedAt.isBefore(adhkar.lastPrayerAt);
  }

  return !adhkar.dueNow.every(isDone) ||
      progress.entries.any(
        (saved) =>
            saved.key.isTimed &&
            saved.value.finishedAt == null &&
            saved.value.isFresh(saved.key, moment.now),
      );
}
