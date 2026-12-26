import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_calendar_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_state.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

import '../../../support/app_harness.dart';
import '../../../support/reliability_fixture.dart';
import '../prayer_day_fixtures.dart';

export '../../../support/app_harness.dart';
export '../../../support/reliability_fixture.dart';
export '../prayer_day_fixtures.dart';

class MockLocationCubit extends MockCubit<LocationState>
    implements LocationCubit {}

class MockPrayerDayCubit extends MockCubit<PrayerDayState>
    implements PrayerDayCubit {}

class MockPrayerCalendarCubit extends MockCubit<PrayerCalendarState>
    implements PrayerCalendarCubit {}

class MockReliabilityCubit extends MockCubit<ReliabilityState>
    implements ReliabilityCubit {}

class MockAlertsSyncCubit extends MockCubit<AlertsSyncState>
    implements AlertsSyncCubit {}

PrayerDayState dayAt(
  int hour,
  int minute, {
  Location location = cairo,
  StaleCause? stale,
  PlaceName? place,
  Failure? failure,
  bool loading = false,
  bool tomorrow = true,
  int? utcOffset,
}) => PrayerDayState(
  day: PrayerDay(
    location: location,
    today: utcOffset == null
        ? friday
        : prayerDayOf(friday.key, utcOffset: utcOffset),
    tomorrow: tomorrow ? saturday : null,
    staleCause: stale,
    timesPlace: place,
    failure: failure,
  ),
  moment: PrayerMoment.at(
    DateTime(2026, 12, 25, hour, minute),
    friday.timings,
    tomorrow: tomorrow ? saturday.timings : null,
  ),
  failure: failure,
  loading: loading,
);

List<PrayerTimes> days(int count, {DateTime? from}) => [
  for (var i = 0; i < count; i++)
    prayerDayOf(
      keyOf((from ?? DateTime(2026, 12, 24)).add(Duration(days: i))),
      day: '${14 + i}',
    ),
];

String keyOf(DateTime day) =>
    '${'${day.day}'.padLeft(2, '0')}-${'${day.month}'.padLeft(2, '0')}-'
    '${day.year}';

void registerHomeFallbacks() {
  registerFallbackValue(cairo);
  registerFallbackValue(CalculationMethod.auto);
  registerFallbackValue(AsrSchool.shafi);
  registerFallbackValue(SystemSettingsTarget.channel);
}

class HomeCubits {
  HomeCubits({
    PrayerDayState? day,
    Location? saved = cairo,
    LocationIssue? issue,
    bool finding = false,
    PrayerCalendarState? calendar,
    ReliabilityState? reliability,
  }) {
    whenListen(
      this.day,
      const Stream<PrayerDayState>.empty(),
      initialState: day ?? dayAt(12, 20),
    );
    whenListen(
      location,
      const Stream<LocationState>.empty(),
      initialState: LocationState(saved: saved, issue: issue, finding: finding),
    );
    whenListen(
      this.calendar,
      const Stream<PrayerCalendarState>.empty(),
      initialState: calendar ?? PrayerCalendarState(days: days(10)),
    );
    whenListen(
      this.reliability,
      const Stream<ReliabilityState>.empty(),
      initialState: reliability ?? ReliabilityLoaded(okStatus()),
    );
    whenListen(
      alerts,
      const Stream<AlertsSyncState>.empty(),
      initialState: const AlertsSyncState(),
    );
    when(() => this.reliability.load()).thenAnswer((_) async {});
    when(
      () =>
          this.reliability.openSettings(any(), channel: any(named: 'channel')),
    ).thenAnswer((_) async => true);
    when(
      () => this.calendar.loadNextMonth(
        location: any(named: 'location'),
        method: any(named: 'method'),
        school: any(named: 'school'),
      ),
    ).thenAnswer((_) async {});
    when(() => this.day.reload()).thenAnswer((_) async {});
  }

  final day = MockPrayerDayCubit();
  final location = MockLocationCubit();
  final calendar = MockPrayerCalendarCubit();
  final reliability = MockReliabilityCubit();
  final alerts = MockAlertsSyncCubit();
  final settings = SettingsCubit();

  Widget provide(Widget child) => MultiBlocProvider(
    providers: [
      BlocProvider<PrayerDayCubit>.value(value: day),
      BlocProvider<LocationCubit>.value(value: location),
      BlocProvider<PrayerCalendarCubit>.value(value: calendar),
      BlocProvider<ReliabilityCubit>.value(value: reliability),
      BlocProvider<AlertsSyncCubit>.value(value: alerts),
      BlocProvider.value(value: settings),
    ],
    child: child,
  );
}

extension HomeHarness on WidgetTester {
  Future<void> pumpHome(
    Widget page,
    HomeCubits cubits, {
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
  }) => pumpApp(
    page,
    above: (_, app) => cubits.provide(app!),
    locale: locale,
    look: look,
    textScale: textScale,
    size: size,
  );
}
