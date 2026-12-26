import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';
import 'package:quran_app/features/home/domain/usecases/load_prayer_day.dart';

import '../../prayer_day_fixtures.dart';

class _MockRepo extends Mock implements PrayerTimesRepository {}

void main() {
  const offline = NetworkFailure('offline');
  const params = LoadPrayerDayParams(
    location: cairo,
    method: CalculationMethod.auto,
    school: AsrSchool.shafi,
  );
  late _MockRepo repo;
  late LoadPrayerDay load;

  setUpAll(() {
    registerFallbackValue(cairo);
    registerFallbackValue(DateTime(2026));
  });

  void stored({StaleCause? cause, bool today = true}) {
    when(
      () => repo.staleCause(
        any(),
        method: any(named: 'method'),
        school: any(named: 'school'),
      ),
    ).thenReturn(cause);
    when(() => repo.cachedDayFor(any())).thenAnswer((i) {
      final date = i.positionalArguments.first as DateTime;
      return switch (date.day) {
        25 when today => friday,
        26 => saturday,
        _ => null,
      };
    });
  }

  void answers(Either<Failure, PrayerTimes> result) => when(
    () => repo.getPrayerTimes(
      any(),
      method: any(named: 'method'),
      school: any(named: 'school'),
    ),
  ).thenAnswer((_) async => result);

  setUp(() {
    repo = _MockRepo();
    when(() => repo.timesPlace).thenReturn((ar: 'الجيزة', en: 'Giza'));
    load = LoadPrayerDay(
      prayerTimesRepository: repo,
      now: () => DateTime(2026, 12, 25, 21),
    );
  });

  test('after Isha the day stays and tomorrow comes with it', () async {
    stored();
    answers(Right(friday));
    expect(await load(params).toList(), [
      Right<Failure, PrayerDay>(
        PrayerDay(location: cairo, today: friday, tomorrow: saturday),
      ),
    ]);
  });

  test('old times show first with their cause, then the new ones', () async {
    stored(cause: StaleCause.place);
    answers(Right(friday));
    final days = await load(params).toList();
    expect(days.first, isA<Right>());
    final stale = days.first.getOrElse(() => throw 'left');
    expect(stale.staleCause, StaleCause.place);
    expect(stale.timesPlace, (ar: 'الجيزة', en: 'Giza'));
    expect(stale.failure, isNull);
    expect(days.last.getOrElse(() => throw 'left').isStale, isFalse);
  });

  test('a failed refresh keeps the old times and says why', () async {
    stored(cause: StaleCause.method);
    answers(const Left(offline));
    final last = (await load(params).toList()).last;
    final day = last.getOrElse(() => throw 'left');
    expect(day.today, friday);
    expect(day.staleCause, StaleCause.method);
    expect(day.failure, offline);
  });

  test('nothing stored and no connection is a failure', () async {
    stored(cause: StaleCause.place, today: false);
    answers(const Left(offline));
    expect(await load(params).toList(), [
      const Left<Failure, PrayerDay>(offline),
    ]);
  });

  test('the automatic method follows the country', () async {
    stored();
    answers(Right(friday));
    await load(params).toList();
    verify(
      () => repo.getPrayerTimes(
        cairo,
        method: CalculationMethod.egypt.aladhanId!,
        school: 0,
      ),
    ).called(1);
  });
}
