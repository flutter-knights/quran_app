import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/usecases/pre_cache_prayer_times.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/widgets/prayer_day_keeper.dart';

import '../../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;
import '../home_harness.dart';

class _MockPreCache extends Mock implements PreCachePrayerTimes {}

void main() {
  late _MockPreCache preCache;
  late HomeCubits cubits;
  late StreamController<PrayerDayState> days;
  late StreamController<LocationState> places;

  setUpAll(() {
    HydratedBloc.storage = MemStorage();
    registerHomeFallbacks();
    registerFallbackValue(
      PreCachePrayerTimesParams(
        location: cairo,
        method: CalculationMethod.auto,
        school: AsrSchool.shafi,
      ),
    );
  });

  setUp(() async {
    await HydratedBloc.storage.clear();
    preCache = _MockPreCache();
    when(() => preCache(any())).thenAnswer((_) async => false);
    sl.registerSingleton<PreCachePrayerTimes>(preCache);
    days = StreamController.broadcast();
    places = StreamController.broadcast();
    cubits = HomeCubits(day: const PrayerDayState());
    whenListen(cubits.day, days.stream, initialState: const PrayerDayState());
    whenListen(
      cubits.location,
      places.stream,
      initialState: const LocationState(saved: cairo),
    );
    when(
      () => cubits.day.load(
        location: any(named: 'location'),
        method: any(named: 'method'),
        school: any(named: 'school'),
      ),
    ).thenAnswer((_) async {});
    cubits.settings.completeOnboarding();
  });
  tearDown(() async {
    await days.close();
    await places.close();
    await sl.unregister<PreCachePrayerTimes>();
  });

  Future<void> pump(WidgetTester tester) =>
      tester.pumpHome(const PrayerDayKeeper(child: SizedBox()), cubits);

  int loads() => verify(
    () => cubits.day.load(
      location: any(named: 'location'),
      method: any(named: 'method'),
      school: any(named: 'school'),
    ),
  ).callCount;

  testWidgets('loads the day at the start', (tester) async {
    await pump(tester);
    expect(loads(), 1);
  });

  testWidgets('a new day arms the alerts and keeps the months', (tester) async {
    await pump(tester);
    clearInteractions(cubits.alerts);
    days.add(dayAt(12, 20));
    await tester.pump();
    verify(() => cubits.alerts.requestSync()).called(1);
    verify(() => preCache(any())).called(1);
  });

  testWidgets('times of another place arm the alerts but fetch nothing', (
    tester,
  ) async {
    await pump(tester);
    days.add(dayAt(12, 20, stale: StaleCause.place));
    await tester.pump();
    verifyNever(() => preCache(any()));
  });

  testWidgets('no alert is armed before setup ends', (tester) async {
    await HydratedBloc.storage.clear();
    cubits = HomeCubits(day: const PrayerDayState(), saved: null);
    whenListen(cubits.day, days.stream, initialState: const PrayerDayState());
    await pump(tester);
    days.add(dayAt(12, 20));
    await tester.pump();
    verifyNever(() => cubits.alerts.requestSync());
  });

  testWidgets('a new place loads its day', (tester) async {
    await pump(tester);
    loads();
    places.add(const LocationState(saved: makkah));
    await tester.pump();
    expect(loads(), 1);
  });

  testWidgets('a new method loads the day again', (tester) async {
    await pump(tester);
    loads();
    cubits.settings.updateCalculationMethod(CalculationMethod.ummAlQura);
    await tester.pump();
    expect(loads(), 1);
  });
}
