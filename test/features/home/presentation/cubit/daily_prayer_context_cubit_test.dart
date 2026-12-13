import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/constants/prayers_list_constants.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/daily_prayer_context.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/usecases/get_daily_prayer_context.dart';
import 'package:quran_app/features/home/presentation/cubit/daily_prayer_context_cubit.dart';

class _MockGetDailyPrayerContext extends Mock
    implements GetDailyPrayerContext {}

void main() {
  late _MockGetDailyPrayerContext usecase;

  final loc = Location(latitude: 30, longitude: 31);

  setUpAll(() {
    registerFallbackValue(
      GetDailyPrayerContextParams(
        location: Location(latitude: 0, longitude: 0),
        method: CalculationMethod.auto,
        school: AsrSchool.shafi,
      ),
    );
  });

  setUp(() {
    usecase = _MockGetDailyPrayerContext();
  });

  DailyPrayerContext makeContext() => DailyPrayerContext(
    location: loc,
    date: '15-05-2025',
    prayerTimes: PrayerTimes(
      key: '15-05-2025',
      timings: const {
        PrayerName.fajr: '04:00',
        PrayerName.sunrise: '05:30',
        PrayerName.dhuhr: '12:00',
        PrayerName.asr: '15:30',
        PrayerName.maghrib: '18:00',
        PrayerName.isha: '19:30',
      },
      date: Date(
        month: '1',
        weekDay: 'Mon',
        year: '1446',
        day: '1',
        enMonth: 'Muharram',
        enWeekDay: 'Mon',
        gregorianDate: '15-05-2025',
      ),
    ),
  );

  Future<void> load(DailyPrayerContextCubit cubit) => cubit.load(
    location: loc,
    method: CalculationMethod.auto,
    school: AsrSchool.shafi,
  );

  void answer(Either<Failure, DailyPrayerContext> result) =>
      when(() => usecase.call(any())).thenAnswer((_) => Stream.value(result));

  blocTest<DailyPrayerContextCubit, DailyPrayerContextState>(
    'load from Initial emits Loading then Loaded',
    build: () {
      answer(Right(makeContext()));
      return DailyPrayerContextCubit(getDailyPrayerContext: usecase);
    },
    act: load,
    expect: () => [
      isA<DailyPrayerContextLoading>(),
      isA<DailyPrayerContextLoaded>(),
    ],
  );

  blocTest<DailyPrayerContextCubit, DailyPrayerContextState>(
    'load from Initial emits Loading then Failed on Left',
    build: () {
      answer(const Left(UnknownFailure('boom')));
      return DailyPrayerContextCubit(getDailyPrayerContext: usecase);
    },
    act: load,
    expect: () => [
      isA<DailyPrayerContextLoading>(),
      isA<DailyPrayerContextFailed>(),
    ],
  );

  blocTest<DailyPrayerContextCubit, DailyPrayerContextState>(
    'Failed carries the typed Failure',
    build: () {
      answer(const Left(TimeoutFailure('timeout')));
      return DailyPrayerContextCubit(getDailyPrayerContext: usecase);
    },
    act: load,
    expect: () => [
      isA<DailyPrayerContextLoading>(),
      isA<DailyPrayerContextFailed>().having(
        (s) => s.failure,
        'failure',
        isA<TimeoutFailure>(),
      ),
    ],
  );

  blocTest<DailyPrayerContextCubit, DailyPrayerContextState>(
    'load from Failed emits Loading',
    build: () {
      answer(Right(makeContext()));
      return DailyPrayerContextCubit(getDailyPrayerContext: usecase);
    },
    seed: () => const DailyPrayerContextFailed(UnknownFailure('boom')),
    act: load,
    expect: () => [
      isA<DailyPrayerContextLoading>(),
      isA<DailyPrayerContextLoaded>(),
    ],
  );

  blocTest<DailyPrayerContextCubit, DailyPrayerContextState>(
    'load from Loaded emits no Loading',
    build: () {
      answer(Right(makeContext()));
      return DailyPrayerContextCubit(getDailyPrayerContext: usecase);
    },
    seed: () => DailyPrayerContextLoaded(makeContext()),
    act: load,
    expect: () => [isA<DailyPrayerContextLoaded>()],
  );

  test('first stream does not overwrite second result', () async {
    final firstController =
        StreamController<Either<Failure, DailyPrayerContext>>();
    final secondContext = makeContext();
    var callCount = 0;
    when(() => usecase.call(any())).thenAnswer((_) {
      callCount++;
      if (callCount == 1) return firstController.stream;
      return Stream.value(Right(secondContext));
    });
    final cubit = DailyPrayerContextCubit(getDailyPrayerContext: usecase);

    unawaited(load(cubit));
    await Future<void>.delayed(Duration.zero);
    await cubit.load(
      location: loc,
      method: CalculationMethod.mwl,
      school: AsrSchool.hanafi,
    );
    await Future<void>.delayed(Duration.zero);
    firstController.add(const Left(UnknownFailure('late')));
    await Future<void>.delayed(Duration.zero);

    expect(
      cubit.state,
      isA<DailyPrayerContextLoaded>().having(
        (s) => s.dailyPrayerContext,
        'context',
        same(secondContext),
      ),
    );

    await firstController.close();
    await cubit.close();
  });

  test('load after close is a no-op', () async {
    final cubit = DailyPrayerContextCubit(getDailyPrayerContext: usecase);
    await cubit.close();

    await load(cubit);

    verifyNever(() => usecase.call(any()));
  });
}
