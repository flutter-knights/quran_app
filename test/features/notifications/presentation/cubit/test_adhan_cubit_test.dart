import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/test_adhan_event.dart';
import 'package:quran_app/features/notifications/domain/usecases/cancel_test_adhan.dart';
import 'package:quran_app/features/notifications/domain/usecases/schedule_test_adhan.dart';
import 'package:quran_app/features/notifications/domain/usecases/watch_test_adhan.dart';
import 'package:quran_app/features/notifications/presentation/cubit/test_adhan_cubit.dart';

class _MockSchedule extends Mock implements ScheduleTestAdhan {}

class _MockCancel extends Mock implements CancelTestAdhan {}

class _MockWatch extends Mock implements WatchTestAdhan {}

void main() {
  late _MockSchedule schedule;
  late _MockCancel cancel;
  late StreamController<TestAdhanEvent> native;

  setUpAll(() {
    registerFallbackValue(NoParams());
    registerFallbackValue(
      const ScheduleTestAdhanParams(
        prayer: PrayerName.fajr,
        alert: PrayerAlert(),
        localeCode: 'ar',
      ),
    );
  });

  setUp(() {
    schedule = _MockSchedule();
    cancel = _MockCancel();
    native = StreamController.broadcast(sync: true);
    when(() => schedule(any())).thenAnswer((_) async => const Right(unit));
    when(() => cancel(any())).thenAnswer((_) async => const Right(unit));
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  void run(void Function(FakeAsync async, TestAdhanCubit cubit) body) =>
      fakeAsync((async) {
        final watch = _MockWatch();
        when(() => watch(any())).thenAnswer((_) => native.stream);
        final cubit = TestAdhanCubit(schedule, cancel, watch);
        body(async, cubit);
        cubit.close();
        async.flushMicrotasks();
      });

  void start(
    FakeAsync async,
    TestAdhanCubit cubit,
    PrayerName prayer, {
    bool blocked = false,
  }) {
    cubit.start(
      prayer,
      alert: const PrayerAlert(),
      localeCode: 'ar',
      blocked: blocked,
    );
    async.flushMicrotasks();
  }

  test('an alert that never comes is called missing, and may still come', () {
    run((async, cubit) {
      start(async, cubit, PrayerName.asr);
      async.elapse(const Duration(seconds: 6));
      expect(cubit.state.phase, TestAdhanPhase.waiting);
      async.elapse(TestAdhanCubit.patience);
      expect(cubit.state.phase, TestAdhanPhase.missing);
      native.add(TestAdhanEvent.playing);
      async.flushMicrotasks();
      expect(cubit.state.phase, TestAdhanPhase.sounding);
    });
  });

  test('counts five seconds, sounds, then ends', () {
    run((async, cubit) {
      start(async, cubit, PrayerName.asr);
      final sent =
          verify(() => schedule(captureAny())).captured.single
              as ScheduleTestAdhanParams;
      expect((sent.prayer, sent.localeCode), (PrayerName.asr, 'ar'));
      expect(cubit.state.secondsLeft, 5);
      async.elapse(const Duration(seconds: 2));
      expect(cubit.state.secondsLeft, 3);
      async.elapse(const Duration(seconds: 3));
      expect(cubit.state.phase, TestAdhanPhase.waiting);
      native.add(TestAdhanEvent.playing);
      expect(cubit.state.phase, TestAdhanPhase.sounding);
      native.add(TestAdhanEvent.ended);
      expect(cubit.state.phase, TestAdhanPhase.arrived);
    });
  });

  test('stopping while waiting cancels it; while sounding it arrived', () {
    run((async, cubit) {
      start(async, cubit, PrayerName.asr);
      cubit.stop();
      async.elapse(const Duration(seconds: 6));
      expect(cubit.state.phase, TestAdhanPhase.cancelled);
      start(async, cubit, PrayerName.asr);
      native.add(TestAdhanEvent.playing);
      cubit.stop();
      async.flushMicrotasks();
      expect(cubit.state.phase, TestAdhanPhase.arrived);
      verify(() => cancel(any())).called(2);
    });
  });

  test('another prayer restarts the countdown with its own sound', () {
    run((async, cubit) {
      start(async, cubit, PrayerName.asr);
      async.elapse(const Duration(seconds: 3));
      start(async, cubit, PrayerName.fajr);
      expect(
        (cubit.state.prayer, cubit.state.secondsLeft),
        (PrayerName.fajr, 5),
      );
      async.elapse(const Duration(seconds: 1));
      expect(cubit.state.secondsLeft, 4);
      verify(() => cancel(any())).called(1);
      verify(() => schedule(any())).called(2);
    });
  });

  test('is not sent when notifications are off', () {
    run((async, cubit) {
      start(async, cubit, PrayerName.asr, blocked: true);
      expect(cubit.state.phase, TestAdhanPhase.blocked);
      verifyNever(() => schedule(any()));
    });
  });

  test('a failed schedule offers a retry', () {
    run((async, cubit) {
      when(
        () => schedule(any()),
      ).thenAnswer((_) async => const Left(UnknownFailure('boom')));
      start(async, cubit, PrayerName.asr);
      expect(cubit.state.phase, TestAdhanPhase.failed);
      when(() => schedule(any())).thenAnswer((_) async => const Right(unit));
      start(async, cubit, PrayerName.asr);
      expect(cubit.state.phase, TestAdhanPhase.waiting);
    });
  });

  test('an iPhone sends no events, so arrival is the end of the count', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    run((async, cubit) {
      start(async, cubit, PrayerName.asr);
      async.elapse(const Duration(seconds: 5));
      expect(cubit.state.phase, TestAdhanPhase.arrived);
    });
  });

  test('leaving the page cancels a test that has not arrived yet', () {
    run((async, cubit) {
      start(async, cubit, PrayerName.asr);
      async.elapse(const Duration(seconds: 5) + TestAdhanCubit.patience);
      expect(cubit.state.phase, TestAdhanPhase.missing);
    });
    verify(() => cancel(any())).called(1);
  });

  test('leaving the page cancels a running test', () {
    run((async, cubit) => start(async, cubit, PrayerName.asr));
    verify(() => cancel(any())).called(1);
  });
}
