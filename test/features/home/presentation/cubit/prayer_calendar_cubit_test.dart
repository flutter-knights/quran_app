import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';
import 'package:quran_app/features/home/domain/usecases/get_prayer_calendar.dart';
import 'package:quran_app/features/home/domain/usecases/load_prayer_month.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_calendar_cubit.dart';

import '../../prayer_day_fixtures.dart';

class _MockRepository extends Mock implements PrayerTimesRepository {}

void main() {
  late _MockRepository repository;
  late List<PrayerTimes> cached;

  setUpAll(() => registerFallbackValue(cairo));
  setUp(() {
    repository = _MockRepository();
    cached = [friday, saturday];
    when(() => repository.cachedDays()).thenAnswer((_) => cached);
  });

  PrayerCalendarCubit build() {
    final cubit = PrayerCalendarCubit(
      getPrayerCalendar: GetPrayerCalendar(prayerTimesRepository: repository),
      loadPrayerMonth: LoadPrayerMonth(prayerTimesRepository: repository),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  When<Future<Either<Failure, Unit>>> onLoad() => when(
    () => repository.loadMonth(
      location: any(named: 'location'),
      year: any(named: 'year'),
      month: any(named: 'month'),
      method: any(named: 'method'),
      school: any(named: 'school'),
    ),
  );

  Future<void> loadNext(PrayerCalendarCubit cubit) => cubit.loadNextMonth(
    location: cairo,
    method: CalculationMethod.auto,
    school: AsrSchool.shafi,
  );

  test('starts from the stored days', () {
    expect(build().state.days, [friday, saturday]);
  });

  test('from skips past days and stops at the first gap', () {
    final monday = prayerDayOf('28-12-2026');
    cached = [friday, saturday, monday];
    final state = build().state;
    expect(state.from(DateTime(2026, 12, 25, 18)), [friday, saturday]);
    expect(state.from(DateTime(2026, 12, 26)), [saturday]);
    expect(state.from(DateTime(2026, 12, 27)), isEmpty);
  });

  test('the next month of December is January, with the method of the '
      'country', () async {
    onLoad().thenAnswer((_) async {
      cached = [...cached, prayerDayOf('01-01-2027')];
      return const Right(unit);
    });
    final cubit = build();
    await loadNext(cubit);
    verify(
      () => repository.loadMonth(
        location: cairo,
        year: 2027,
        month: 1,
        method: 5,
        school: 0,
      ),
    ).called(1);
    expect(cubit.state.days, hasLength(3));
    expect(cubit.state.loading, isFalse);
  });

  test('a failure keeps the days and can be tried again', () async {
    onLoad().thenAnswer((_) async => const Left(NetworkFailure('offline')));
    final cubit = build();
    await loadNext(cubit);
    expect(cubit.state.failure, isA<NetworkFailure>());
    expect(cubit.state.days, [friday, saturday]);
    onLoad().thenAnswer((_) async => const Right(unit));
    await loadNext(cubit);
    expect(cubit.state.failure, isNull);
  });

  test('two taps load once', () async {
    onLoad().thenAnswer((_) async => const Right(unit));
    final cubit = build();
    await Future.wait([loadNext(cubit), loadNext(cubit)]);
    verify(
      () => repository.loadMonth(
        location: any(named: 'location'),
        year: any(named: 'year'),
        month: any(named: 'month'),
        method: any(named: 'method'),
        school: any(named: 'school'),
      ),
    ).called(1);
  });
}
