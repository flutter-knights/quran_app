import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/test_adhan_event.dart';
import 'package:quran_app/features/notifications/domain/usecases/cancel_test_adhan.dart';
import 'package:quran_app/features/notifications/domain/usecases/schedule_test_adhan.dart';
import 'package:quran_app/features/notifications/domain/usecases/watch_test_adhan.dart';

part 'test_adhan_state.dart';

class TestAdhanCubit extends Cubit<TestAdhanState> {
  TestAdhanCubit(this._schedule, this._cancel, WatchTestAdhan watch)
    : super(const TestAdhanState(phase: TestAdhanPhase.cancelled)) {
    _events = watch(NoParams()).listen(_onEvent);
  }

  static const seconds = 5;
  static const patience = Duration(seconds: 15);

  final ScheduleTestAdhan _schedule;
  final CancelTestAdhan _cancel;
  late final StreamSubscription<TestAdhanEvent> _events;
  Timer? _timer;

  Future<void> start(
    PrayerName prayer, {
    required PrayerAlert alert,
    required String localeCode,
    bool blocked = false,
  }) async {
    final running = _mayStillSound;
    _timer?.cancel();
    emit(
      TestAdhanState(
        prayer: prayer,
        phase: blocked ? TestAdhanPhase.blocked : TestAdhanPhase.waiting,
      ),
    );
    if (running) await _cancel(NoParams());
    if (blocked || isClosed || state.prayer != prayer) return;
    final result = await _schedule(
      ScheduleTestAdhanParams(
        prayer: prayer,
        alert: alert,
        localeCode: localeCode,
      ),
    );
    if (isClosed || state.prayer != prayer || !state.isWaiting) return;
    if (result.isLeft()) return _show(TestAdhanPhase.failed);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final left = state.secondsLeft - 1;
    emit(state.copyWith(secondsLeft: left));
    if (left > 0) return;
    _timer?.cancel();
    if (defaultTargetPlatform != TargetPlatform.android) {
      return _show(TestAdhanPhase.arrived);
    }
    _timer = Timer(patience, () => _show(TestAdhanPhase.missing));
  }

  bool get _mayStillSound =>
      state.isRunning || state.phase == TestAdhanPhase.missing;

  void _onEvent(TestAdhanEvent event) {
    if (!_mayStillSound) return;
    _show(switch (event) {
      TestAdhanEvent.playing => TestAdhanPhase.sounding,
      TestAdhanEvent.shown || TestAdhanEvent.ended => TestAdhanPhase.arrived,
      TestAdhanEvent.blocked => TestAdhanPhase.blocked,
    });
  }

  void unblock() {
    if (state.phase == TestAdhanPhase.blocked) _show(TestAdhanPhase.cancelled);
  }

  Future<void> stop() async {
    if (!state.isRunning) return;
    _show(state.isWaiting ? TestAdhanPhase.cancelled : TestAdhanPhase.arrived);
    await _cancel(NoParams());
  }

  void _show(TestAdhanPhase phase) {
    _timer?.cancel();
    emit(state.copyWith(phase: phase));
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    if (_mayStillSound) await _cancel(NoParams());
    await _events.cancel();
    return super.close();
  }
}
