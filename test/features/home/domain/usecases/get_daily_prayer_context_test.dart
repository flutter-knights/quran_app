import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/daily_prayer_context.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';
import 'package:quran_app/features/home/domain/usecases/get_daily_prayer_context.dart';

class _MockRepo extends Mock implements PrayerTimesRepository {}

PrayerTimes _day(String gregorian) => PrayerTimes(
  key: gregorian,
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
    gregorianDate: gregorian,
  ),
);

void main() {
  late _MockRepo repo;
  late GetDailyPrayerContext usecase;

  final now = DateTime(2025, 5, 15, 10);
  final location = Location(latitude: 30, longitude: 31, enCountry: 'Egypt');
  final params = GetDailyPrayerContextParams(
    location: location,
    method: CalculationMethod.mwl,
    school: AsrSchool.shafi,
  );
  final cached = _day('15-05-2025');
  final fetched = _day('16-05-2025');

  setUpAll(() {
    registerFallbackValue(location);
  });

  setUp(() {
    repo = _MockRepo();
    usecase = GetDailyPrayerContext(
      prayerTimesRepository: repo,
      now: () => now,
    );
  });

  void isCurrent(bool value) => when(
    () => repo.isCurrent(
      any(),
      method: any(named: 'method'),
      school: any(named: 'school'),
    ),
  ).thenReturn(value);

  void fetchReturns(Either<Failure, PrayerTimes> result) => when(
    () => repo.getPrayerTimes(
      any(),
      method: any(named: 'method'),
      school: any(named: 'school'),
    ),
  ).thenAnswer((_) async => result);

  Matcher context({required bool stale, required PrayerTimes times}) =>
      isA<Right<Failure, DailyPrayerContext>>().having(
        (r) => r.getOrElse(() => throw StateError('left')),
        'context',
        isA<DailyPrayerContext>()
            .having((c) => c.stale, 'stale', stale)
            .having((c) => c.prayerTimes, 'prayerTimes', times)
            .having((c) => c.location, 'location', location)
            .having((c) => c.date, 'date', times.date.gregorianDate),
      );

  test('current signature yields the getPrayerTimes result only', () async {
    isCurrent(true);
    fetchReturns(Right(fetched));

    final results = await usecase(params).toList();

    expect(results, [context(stale: false, times: fetched)]);
    verifyNever(() => repo.cachedDayFor(any()));
  });

  test('stale with a cached day yields stale then fresh', () async {
    isCurrent(false);
    when(() => repo.cachedDayFor(now)).thenReturn(cached);
    fetchReturns(Right(fetched));

    expect(
      usecase(params),
      emitsInOrder([
        context(stale: true, times: cached),
        context(stale: false, times: fetched),
        emitsDone,
      ]),
    );
  });

  test(
    'stale with a cached day and a failing fetch yields only the stale value',
    () async {
      isCurrent(false);
      when(() => repo.cachedDayFor(now)).thenReturn(cached);
      fetchReturns(const Left(TimeoutFailure('timeout')));

      final results = await usecase(params).toList();

      expect(results, [context(stale: true, times: cached)]);
    },
  );

  test('stale with no cached day yields the Left', () async {
    isCurrent(false);
    when(() => repo.cachedDayFor(now)).thenReturn(null);
    fetchReturns(const Left(TimeoutFailure('timeout')));

    final results = await usecase(params).toList();

    expect(results, [isA<Left<Failure, DailyPrayerContext>>()]);
  });

  test(
    'stale with no cached day yields the fetched day when it arrives',
    () async {
      isCurrent(false);
      when(() => repo.cachedDayFor(now)).thenReturn(null);
      fetchReturns(Right(fetched));

      final results = await usecase(params).toList();

      expect(results, [context(stale: false, times: fetched)]);
    },
  );

  test('auto resolves once and both calls get the resolved ids', () async {
    isCurrent(false);
    when(() => repo.cachedDayFor(now)).thenReturn(cached);
    fetchReturns(Right(fetched));

    await usecase(
      GetDailyPrayerContextParams(
        location: location,
        method: CalculationMethod.auto,
        school: AsrSchool.hanafi,
      ),
    ).toList();

    verify(() => repo.isCurrent(location, method: 5, school: 1)).called(1);
    verify(() => repo.getPrayerTimes(location, method: 5, school: 1)).called(1);
  });
}
