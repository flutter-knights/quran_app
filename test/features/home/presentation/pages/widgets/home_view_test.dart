import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/di/dependency_injection.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/core/widgets/design/home_skeleton.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_moment_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_prefs_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_progress_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/current_adhkar_card.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/set_row.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/daily_hadith_cubit.dart';
import 'package:quran_app/features/home/domain/entities/daily_prayer_context.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/usecases/get_daily_prayer_context.dart';
import 'package:quran_app/features/home/presentation/cubit/daily_prayer_context_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_countdown_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/home_view.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/location_recovery_card.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/prayers_list.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/quick_access_grid.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/cubit/last_read/last_read_cubit.dart';

import '../../../../adhkar/adhkar_fixture.dart';
import '../../../../adhkar/presentation/adhkar_harness.dart';
import '../../../../notifications/presentation/alerts_test_harness.dart';

class _MockGetDailyPrayerContext extends Mock
    implements GetDailyPrayerContext {}

class _MockLocationCubit extends MockCubit<LocationState>
    implements LocationCubit {}

class _MockLastRead extends MockCubit<LastRead?> implements LastReadCubit {}

class _MockHadith extends MockCubit<DailyHadithState>
    implements DailyHadithCubit {}

class _MockScheduler extends Mock implements PrayerNotificationScheduler {}

void main() {
  late _MockGetDailyPrayerContext usecase;
  late DailyPrayerContextCubit contextCubit;
  late _MockLocationCubit locationCubit;
  late _MockLastRead lastRead;
  late _MockHadith hadith;
  late _MockScheduler scheduler;
  late SettingsCubit settings;
  late StreamController<LocationState> locationStates;
  late AdhkarProgressCubit progress;
  late DateTime now;

  final saved = Location(
    latitude: 30,
    longitude: 31,
    city: 'Cairo',
    enCity: 'Cairo',
    enCountry: 'Egypt',
  );
  final other = Location(latitude: 21, longitude: 39);
  const denied = LocationState(issue: LocationIssue.denied);

  DailyPrayerContext makeContext({bool stale = false}) => DailyPrayerContext(
    location: saved,
    date: '15-05-2025',
    stale: stale,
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

  setUpAll(() {
    HydratedBloc.storage = MemStorage();
    registerFallbackValue(
      GetDailyPrayerContextParams(
        location: Location(latitude: 0, longitude: 0),
        method: CalculationMethod.auto,
        school: AsrSchool.shafi,
      ),
    );
  });

  setUp(() async {
    await HydratedBloc.storage.clear();
    settings = SettingsCubit();
    now = DateTime(2026, 12, 24, 16, 30);
    progress = AdhkarProgressCubit(clock: () => now);
    sl.registerFactory(
      () => AdhkarMomentCubit(FakePrayerDays(), clock: () => now),
    );
    usecase = _MockGetDailyPrayerContext();
    contextCubit = DailyPrayerContextCubit(getDailyPrayerContext: usecase);
    locationCubit = _MockLocationCubit();
    locationStates = StreamController<LocationState>();
    lastRead = _MockLastRead();
    whenListen(lastRead, const Stream<LastRead?>.empty());
    when(() => lastRead.state).thenReturn(null);
    hadith = _MockHadith();
    whenListen(
      hadith,
      const Stream<DailyHadithState>.empty(),
      initialState: const DailyHadithUnavailable(),
    );
    when(() => hadith.load()).thenAnswer((_) async {});
    scheduler = _MockScheduler();
    when(
      () => scheduler.areNotificationsEnabled(),
    ).thenAnswer((_) async => true);
    sl.registerSingleton<DailyHadithCubit>(hadith);
    sl.registerSingleton<PrayerNotificationScheduler>(scheduler);
  });

  tearDown(() async {
    await sl.unregister<DailyHadithCubit>();
    await sl.unregister<AdhkarMomentCubit>();
    await progress.close();
    await sl.unregister<PrayerNotificationScheduler>();
    await contextCubit.close();
    await locationStates.close();
    await settings.close();
  });

  Future<void> pumpHome(WidgetTester tester, LocationState initial) async {
    whenListen(locationCubit, locationStates.stream, initialState: initial);
    await tester.pumpWidget(
      alertsApp(
        settings: settings,
        locale: 'en',
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: contextCubit),
            BlocProvider<LocationCubit>.value(value: locationCubit),
            BlocProvider<LastReadCubit>.value(value: lastRead),
            BlocProvider(create: (_) => PrayerCountdownCubit()),
            BlocProvider<AdhkarCatalogCubit>(create: (_) => FakeCatalog()),
            BlocProvider.value(value: progress),
            BlocProvider(create: (_) => AdhkarPrefsCubit()),
          ],
          child: const HomeView(),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> emitLocation(WidgetTester tester, LocationState state) async {
    locationStates.add(state);
    await tester.idle();
    await tester.pump();
  }

  Future<void> loadContext(Location location) => contextCubit.load(
    location: location,
    method: CalculationMethod.auto,
    school: AsrSchool.shafi,
  );

  testWidgets('nothing saved and no issue shows HomeSkeleton', (tester) async {
    await pumpHome(tester, const LocationState());

    expect(find.byType(HomeSkeleton), findsOneWidget);
    expect(find.byType(LocationRecoveryCard), findsNothing);
  });

  testWidgets(
    'nothing saved and denied shows the card; a resume check that fails keeps it',
    (tester) async {
      await pumpHome(tester, denied);

      expect(find.byType(LocationRecoveryCard), findsOneWidget);
      expect(find.byType(HomeSkeleton), findsNothing);

      await emitLocation(tester, denied);

      expect(find.byType(LocationRecoveryCard), findsOneWidget);
      expect(find.byType(HomeSkeleton), findsNothing);
    },
  );

  testWidgets(
    'onboarding grant then home: skeleton, not the card, while the first fix runs',
    (tester) async {
      await pumpHome(tester, denied);
      expect(find.byType(LocationRecoveryCard), findsOneWidget);

      await emitLocation(tester, const LocationState());

      expect(find.byType(HomeSkeleton), findsOneWidget);
      expect(find.byType(LocationRecoveryCard), findsNothing);
    },
  );

  testWidgets('the card button asks for access and reports a failure', (
    tester,
  ) async {
    when(
      () => locationCubit.requestAndRefresh(),
    ).thenAnswer((_) async => LocationRequestResult.failed);
    await pumpHome(tester, denied);

    await tester.tap(find.text('Enable location'));
    await tester.pump();
    await tester.pump();

    verify(() => locationCubit.requestAndRefresh()).called(1);
    expect(find.text('Couldn\'t find your location'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('the result shows even when the card is gone by then', (
    tester,
  ) async {
    final result = Completer<LocationRequestResult>();
    when(
      () => locationCubit.requestAndRefresh(),
    ).thenAnswer((_) => result.future);
    await pumpHome(tester, denied);
    await tester.tap(find.text('Enable location'));
    await tester.pump();

    await emitLocation(tester, LocationState(saved: saved));
    expect(find.byType(LocationRecoveryCard), findsNothing);
    result.complete(LocationRequestResult.refreshed);
    await tester.pump();
    await tester.pump();

    expect(find.text('Location updated'), findsOneWidget);
  });

  testWidgets('opening settings shows no message', (tester) async {
    when(
      () => locationCubit.requestAndRefresh(),
    ).thenAnswer((_) async => LocationRequestResult.openedSettings);
    await pumpHome(tester, denied);

    await tester.tap(find.text('Enable location'));
    await tester.pump();
    await tester.pump();

    expect(find.byType(SnackBar), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('saved location with cached times: no skeleton after the first '
      'frame', (tester) async {
    final network = StreamController<Either<Failure, DailyPrayerContext>>();
    addTearDown(network.close);
    when(() => usecase.call(any())).thenAnswer((_) {
      network.add(Right(makeContext(stale: true)));
      return network.stream;
    });
    await loadContext(saved);

    await pumpHome(tester, LocationState(saved: saved));

    expect(find.byType(PrayersList), findsOneWidget);
    expect(find.byType(HomeSkeleton), findsNothing);
    expect(find.byType(LocationRecoveryCard), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('stale context shows Not updated yet', (tester) async {
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) => Stream.value(Right(makeContext(stale: true))));
    await loadContext(saved);

    await pumpHome(tester, LocationState(saved: saved));

    expect(find.text('Not updated yet'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a fresh context does not show Not updated yet', (tester) async {
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) => Stream.value(Right(makeContext())));
    await loadContext(saved);

    await pumpHome(tester, LocationState(saved: saved));

    expect(find.text('Not updated yet'), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('a prayer failure shows prayer_loadError, not '
      'mushaf_audioErrorHint', (tester) async {
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) => Stream.value(const Left(TimeoutFailure('timeout'))));
    await loadContext(saved);

    await pumpHome(tester, LocationState(saved: saved));

    final english = PendingS.forLanguage('en');
    expect(find.text(english.prayer_loadError), findsOneWidget);
    expect(find.text(english.mushaf_audioErrorHint), findsNothing);
    expect(find.byType(LocationRecoveryCard), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('the retry button reloads with the saved location', (
    tester,
  ) async {
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) => Stream.value(const Left(TimeoutFailure('timeout'))));
    await loadContext(other);
    await pumpHome(tester, LocationState(saved: saved));

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    final params = verify(
      () => usecase.call(captureAny()),
    ).captured.cast<GetDailyPrayerContextParams>();
    expect(params.map((p) => p.location), [other, saved]);
  });

  group('adhkar card', () {
    final evening = adhkarCategory(AdhkarCategoryId.evening);
    final morning = adhkarCategory(AdhkarCategoryId.morning);
    final afterPrayer = adhkarCategory(AdhkarCategoryId.afterPrayer);

    Future<List<(AdhkarCategoryId, bool)>> rowsAt(
      WidgetTester tester,
      DateTime time,
    ) async {
      now = time;
      when(
        () => usecase.call(any()),
      ).thenAnswer((_) => Stream.value(Right(makeContext())));
      await loadContext(saved);
      await pumpHome(tester, LocationState(saved: saved));
      await tester.pumpAndSettle();
      return [
        for (final row in tester.widgetList<SetRow>(
          find.descendant(
            of: find.byType(CurrentAdhkarCard),
            matching: find.byType(SetRow),
          ),
        ))
          (
            row.category.id,
            find
                .descendant(of: find.byWidget(row), matching: find.text('Now'))
                .evaluate()
                .isNotEmpty,
          ),
      ];
    }

    testWidgets('shows the current set', (tester) async {
      expect(await rowsAt(tester, DateTime(2026, 12, 24, 16, 30)), [
        (evening.id, true),
      ]);
    });

    testWidgets('after a prayer its adhkar come first', (tester) async {
      expect(await rowsAt(tester, DateTime(2026, 12, 24, 15, 10)), [
        (afterPrayer.id, true),
        (evening.id, true),
      ]);
    });

    testWidgets('a set left half way comes after the current one', (
      tester,
    ) async {
      now = DateTime(2026, 12, 24, 6);
      progress.moveTo(morning.id, morning.items[6]);
      expect(await rowsAt(tester, DateTime(2026, 12, 24, 16, 30)), [
        (evening.id, true),
        (morning.id, false),
      ]);
      expect(find.text('7 of 13'), findsOneWidget);
    });

    testWidgets('after Fajr a sleep set left half way does not hide the '
        'morning', (tester) async {
      final sleep = adhkarCategory(AdhkarCategoryId.sleep);
      now = DateTime(2026, 12, 23, 23, 30);
      progress.moveTo(sleep.id, sleep.items[2]);
      expect(await rowsAt(tester, DateTime(2026, 12, 24, 5, 30)), [
        (afterPrayer.id, true),
        (morning.id, true),
      ]);
    });

    testWidgets('nothing once the current set is done', (tester) async {
      now = DateTime(2026, 12, 24, 16, 20);
      progress.finish(evening.id);
      expect(await rowsAt(tester, DateTime(2026, 12, 24, 16, 30)), isEmpty);
      expect(tester.getSize(find.byType(CurrentAdhkarCard)).height, 0);
    });
  });

  testWidgets('quick access stays reachable without a location and without '
      'prayer times', (tester) async {
    await pumpHome(tester, denied);
    expect(find.byType(QuickAccessGrid), findsOneWidget);
    expect(find.text('Adhkar'), findsOneWidget);
    when(
      () => usecase.call(any()),
    ).thenAnswer((_) => Stream.value(const Left(TimeoutFailure('timeout'))));
    await loadContext(saved);
    await emitLocation(tester, LocationState(saved: saved));
    expect(
      find.text(PendingS.forLanguage('en').prayer_loadError),
      findsOneWidget,
    );
    expect(find.byType(QuickAccessGrid), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
