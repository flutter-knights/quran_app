import 'package:hydrated_bloc/hydrated_bloc.dart';

import '../../domain/entities/adhkar_category.dart';
import '../../domain/entities/dhikr.dart';
import '../../domain/entities/set_progress.dart';

typedef AdhkarProgressState = Map<AdhkarCategoryId, SetProgress>;

class AdhkarProgressCubit extends HydratedCubit<AdhkarProgressState> {
  AdhkarProgressCubit({DateTime Function() clock = DateTime.now})
    : _clock = clock,
      super(const {});

  final DateTime Function() _clock;

  SetStatus statusOf(AdhkarCategory category, {DateTime? lastPrayerAt}) =>
      SetStatus.of(
        category,
        state[category.id],
        now: _clock(),
        lastPrayerAt: lastPrayerAt,
      );

  void open(AdhkarCategory category, {DateTime? lastPrayerAt}) {
    expireStale();
    if (state[category.id] == null) return;
    final startsClean = switch (statusOf(
      category,
      lastPrayerAt: lastPrayerAt,
    )) {
      SetUntouched() => true,
      SetInProgress() => false,
      SetFinished() => category.id == AdhkarCategoryId.tasbih,
    };
    if (startsClean) restart(category.id);
  }

  CountStep count(AdhkarCategoryId id, Dhikr dhikr) {
    if (_dropIfStale(id)) return CountStep.none;
    final (next, step) = _of(id).count(dhikr, _clock());
    if (step != CountStep.none) _put(id, next);
    return step;
  }

  void undo(AdhkarCategoryId id, Dhikr dhikr) {
    if (_dropIfStale(id)) return;
    _put(id, _of(id).undo(dhikr, _clock()));
  }

  void moveTo(AdhkarCategoryId id, Dhikr dhikr) {
    if (_dropIfStale(id)) return;
    _put(id, _of(id).moveTo(dhikr, _clock()));
  }

  void finish(AdhkarCategoryId id) {
    if (_dropIfStale(id)) return;
    _put(id, _of(id).finish(_clock()));
  }

  void restart(AdhkarCategoryId id) => emit({...state}..remove(id));

  void expireStale() {
    final now = _clock();
    if (state.entries.every((entry) => entry.value.isFresh(entry.key, now))) {
      return;
    }
    emit({
      for (final entry in state.entries)
        if (entry.value.isFresh(entry.key, now)) entry.key: entry.value,
    });
  }

  bool _dropIfStale(AdhkarCategoryId id) {
    final progress = state[id];
    if (progress == null || progress.isFresh(id, _clock())) return false;
    restart(id);
    return true;
  }

  SetProgress _of(AdhkarCategoryId id) =>
      state[id] ?? SetProgress(touchedAt: _clock());

  void _put(AdhkarCategoryId id, SetProgress progress) =>
      emit({...state, id: progress});

  @override
  AdhkarProgressState fromJson(Map<String, dynamic> json) {
    final now = _clock();
    final byName = AdhkarCategoryId.values.asNameMap();
    return {
      for (final entry in json.entries)
        if (byName[entry.key] case final id?)
          if (_progressFrom(entry.value) case final progress?
              when progress.isFresh(id, now))
            id: progress,
    };
  }

  static SetProgress? _progressFrom(Object? json) {
    if (json is! Map) return null;
    final touchedAt = _dateFrom(json['touchedAt']);
    if (touchedAt == null) return null;
    final currentId = json['currentId'];
    final counts = json['counts'];
    return SetProgress(
      touchedAt: touchedAt,
      currentId: currentId is String ? currentId : null,
      counts: {
        if (counts is Map)
          for (final MapEntry(:key, :value) in counts.entries)
            if (key is String && value is int) key: value,
      },
      finishedAt: _dateFrom(json['finishedAt']),
    );
  }

  static DateTime? _dateFrom(Object? millis) =>
      millis is int ? DateTime.fromMillisecondsSinceEpoch(millis) : null;

  @override
  Map<String, dynamic> toJson(AdhkarProgressState state) => {
    for (final MapEntry(key: id, value: progress) in state.entries)
      id.name: {
        'touchedAt': progress.touchedAt.millisecondsSinceEpoch,
        'currentId': progress.currentId,
        'counts': progress.counts,
        'finishedAt': progress.finishedAt?.millisecondsSinceEpoch,
      },
  };
}
