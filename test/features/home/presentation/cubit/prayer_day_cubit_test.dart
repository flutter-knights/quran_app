import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/usecases/load_prayer_day.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';

import '../../prayer_day_fixtures.dart';

class _FakeLoad implements LoadPrayerDay {
  final loads = <StreamController<Either<Failure, PrayerDay>>>[];

  @override
  Stream<Either<Failure, PrayerDay>> call(LoadPrayerDayParams params) {
    final controller = StreamController<Either<Failure, PrayerDay>>();
    loads.add(controller);
    return controller.stream;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final day = PrayerDay(location: cairo, today: friday, tomorrow: saturday);

  void run(
    DateTime start,
    void Function(FakeAsync async, PrayerDayCubit cubit, _FakeLoad load) body,
  ) => fakeAsync((async) {
    final load = _FakeLoad();
    final cubit = PrayerDayCubit(
      loadPrayerDay: load,
      now: async.getClock(start).now,
    );
    cubit.load(
      location: cairo,
      method: CalculationMethod.auto,
      school: AsrSchool.shafi,
    );
    async.flushMicrotasks();
    body(async, cubit, load);
    cubit.close();
    async.flushMicrotasks();
  });

  test('loading, then the day with its moment', () {
    run(DateTime(2026, 12, 25, 12, 20), (async, cubit, load) {
      expect(cubit.state.loading, isTrue);
      expect(cubit.state.day, isNull);
      load.loads.single.add(Right(day));
      async.flushMicrotasks();
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.moment?.current, PrayerName.dhuhr);
    });
  });

  test('ticks at the start of each minute', () {
    run(DateTime(2026, 12, 25, 12, 20, 45), (async, cubit, load) {
      load.loads.single.add(Right(day));
      async.flushMicrotasks();
      final first = cubit.state.moment;
      async.elapse(const Duration(seconds: 14));
      expect(cubit.state.moment, first);
      async.elapse(const Duration(seconds: 1));
      expect(cubit.state.moment?.now, DateTime(2026, 12, 25, 12, 21));
      async.elapse(const Duration(minutes: 1));
      expect(cubit.state.moment?.now, DateTime(2026, 12, 25, 12, 22));
    });
  });

  test('counts seconds in the last ten minutes, then turns to the prayer', () {
    run(DateTime(2026, 12, 25, 14, 42, 50), (async, cubit, load) {
      load.loads.single.add(Right(day));
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 3));
      expect(cubit.state.moment?.untilChange, const Duration(seconds: 7));
      async.elapse(const Duration(seconds: 7));
      expect(cubit.state.moment?.current, PrayerName.asr);
      expect(cubit.state.moment?.next, PrayerName.maghrib);
    });
  });

  test('midnight loads the new day', () {
    run(DateTime(2026, 12, 25, 23, 59), (async, cubit, load) {
      load.loads.single.add(Right(day));
      async.flushMicrotasks();
      expect(cubit.state.moment?.current, PrayerName.isha);
      async.elapse(const Duration(minutes: 1));
      expect(load.loads, hasLength(2));
      load.loads.last.add(Right(PrayerDay(location: cairo, today: saturday)));
      async.flushMicrotasks();
      expect(cubit.state.day?.today, saturday);
      expect(cubit.state.moment?.current, PrayerName.isha);
      expect(cubit.state.moment?.nextIsTomorrow, isFalse);
    });
  });

  test('a late answer of an older load is ignored', () {
    run(DateTime(2026, 12, 25, 12), (async, cubit, load) {
      cubit.reload();
      async.flushMicrotasks();
      load.loads.last.add(Right(day));
      async.flushMicrotasks();
      load.loads.first.add(const Left(UnknownFailure('old')));
      async.flushMicrotasks();
      expect(cubit.state.day, day);
      expect(cubit.state.failure, isNull);
    });
  });

  test('old times stay marked as loading until the answer', () {
    run(DateTime(2026, 12, 25, 12), (async, cubit, load) {
      PrayerDay stale({Failure? failure}) => PrayerDay(
        location: cairo,
        today: friday,
        staleCause: StaleCause.place,
        failure: failure,
      );
      load.loads.single.add(Right(stale()));
      async.flushMicrotasks();
      expect(cubit.state.loading, isTrue);
      load.loads.single.add(Right(stale(failure: const UnknownFailure('x'))));
      async.flushMicrotasks();
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.day?.failure, isNotNull);
    });
  });

  test('a load that breaks is a failure, not an endless load', () {
    run(DateTime(2026, 12, 25, 12, 20), (async, cubit, load) {
      load.loads.single.addError(StateError('disk full'));
      async.flushMicrotasks();
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.failure, isA<UnknownFailure>());
    });
  });
}
