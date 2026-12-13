import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/location_recovery_card.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_rose.dart';
import 'package:quran_app/features/qibla/domain/entities/qibla_direction.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/pages/qibla_page.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_skeleton.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_fallback_card.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/generated/l10n.dart';

import '../../../notifications/presentation/alerts_test_harness.dart';

class _MockQiblaCubit extends MockCubit<QiblaState> implements QiblaCubit {}

void main() {
  late _MockQiblaCubit cubit;
  late MockLocationCubit location;
  late StreamController<LocationState> locationStates;
  late SettingsCubit settings;
  final makkah = Location(latitude: 21.4, longitude: 39.8);
  final cairo = Location(latitude: 30.0, longitude: 31.2);
  const denied = LocationState(issue: LocationIssue.denied);

  setUpAll(() {
    HydratedBloc.storage = MemStorage();
    registerFallbackValue(Location(latitude: 0, longitude: 0));
  });

  setUp(() {
    cubit = _MockQiblaCubit();
    when(() => cubit.setLocation(any())).thenAnswer((_) async {});
    location = MockLocationCubit();
    locationStates = StreamController<LocationState>();
    settings = SettingsCubit();
  });

  tearDown(() async {
    await locationStates.close();
    await settings.close();
  });

  Widget host(LocationState initial) {
    whenListen(location, locationStates.stream, initialState: initial);
    return MaterialApp(
      localizationsDelegates: const [
        S.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: S.delegate.supportedLocales,
      home: MultiBlocProvider(
        providers: [
          BlocProvider<QiblaCubit>.value(value: cubit),
          BlocProvider<LocationCubit>.value(value: location),
          BlocProvider<SettingsCubit>.value(value: settings),
        ],
        child: const QiblaPage(),
      ),
    );
  }

  Future<void> emitLocation(WidgetTester tester, LocationState state) async {
    locationStates.add(state);
    await tester.idle();
    await tester.pump();
  }

  testWidgets('shows skeleton while loading', (tester) async {
    when(() => cubit.state).thenReturn(const QiblaLoading());
    await tester.pumpWidget(host(LocationState(saved: makkah)));
    expect(find.byType(QiblaSkeleton), findsOneWidget);
    // Drain the app-bar chip's flutter_animate press timers before teardown.
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('shows fallback card when hasCompass is false', (tester) async {
    when(() => cubit.state).thenReturn(
      const QiblaLoaded(
        direction: QiblaDirection(
          bearing: 136,
          distanceKm: 1287,
          rose: CompassRose.se,
        ),
        locationName: 'Cairo',
        hasCompass: false,
      ),
    );
    await tester.pumpWidget(host(LocationState(saved: makkah)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(QiblaFallbackCard), findsOneWidget);
  });

  testWidgets('nothing saved and no issue shows QiblaSkeleton', (tester) async {
    when(() => cubit.state).thenReturn(const QiblaInitial());
    await tester.pumpWidget(host(const LocationState()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(QiblaSkeleton), findsOneWidget);
    expect(find.byType(LocationRecoveryCard), findsNothing);
  });

  testWidgets(
    'nothing saved and denied shows the card; its action calls requestAndRefresh',
    (tester) async {
      when(() => cubit.state).thenReturn(const QiblaInitial());
      when(
        () => location.requestAndRefresh(),
      ).thenAnswer((_) async => LocationRequestResult.failed);
      await tester.pumpWidget(host(denied));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(LocationRecoveryCard), findsOneWidget);
      expect(find.byType(QiblaSkeleton), findsNothing);

      await tester.tap(find.text('Enable location'));
      await tester.pump();
      await tester.pump();

      verify(() => location.requestAndRefresh()).called(1);
      verifyNever(() => cubit.recalibrate());
      expect(find.text('Couldn\'t find your location'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 200));
    },
  );

  testWidgets(
    'nothing saved and denied keeps the card when a resume check fails again',
    (tester) async {
      when(() => cubit.state).thenReturn(const QiblaInitial());
      await tester.pumpWidget(host(denied));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(LocationRecoveryCard), findsOneWidget);

      await emitLocation(tester, denied);

      expect(find.byType(LocationRecoveryCard), findsOneWidget);
      expect(find.byType(QiblaSkeleton), findsNothing);
      verifyNever(() => cubit.setLocation(any()));
      await tester.pump(const Duration(milliseconds: 200));
    },
  );

  testWidgets(
    'a saved location arriving while the card shows calls setLocation',
    (tester) async {
      when(() => cubit.state).thenReturn(const QiblaInitial());
      await tester.pumpWidget(host(denied));
      await tester.pump(const Duration(milliseconds: 200));
      verifyNever(() => cubit.setLocation(any()));

      await emitLocation(tester, LocationState(saved: makkah));

      verify(() => cubit.setLocation(makkah)).called(1);
      expect(find.byType(LocationRecoveryCard), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
    },
  );

  testWidgets(
    'a changed saved location calls setLocation; an issue change does not',
    (tester) async {
      when(() => cubit.state).thenReturn(const QiblaLoading());
      await tester.pumpWidget(host(LocationState(saved: makkah)));
      await tester.pump(const Duration(milliseconds: 200));
      verifyNever(() => cubit.setLocation(any()));

      await emitLocation(
        tester,
        LocationState(saved: makkah, issue: LocationIssue.unavailable),
      );
      verifyNever(() => cubit.setLocation(any()));

      await emitLocation(tester, LocationState(saved: cairo));

      verify(() => cubit.setLocation(cairo)).called(1);
      await tester.pump(const Duration(milliseconds: 200));
    },
  );
}
