import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/features/home/domain/entities/daily_prayer_context.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/home_app_bar.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

import '../../../../notifications/presentation/alerts_test_harness.dart';

void main() {
  late SettingsCubit settings;
  late MockLocationCubit location;
  late StreamController<LocationState> states;

  final cairo = Location(
    latitude: 30,
    longitude: 31,
    city: 'القاهرة',
    enCity: 'Cairo',
    country: 'مصر',
    enCountry: 'Egypt',
  );
  final unnamed = Location(latitude: 30, longitude: 31);
  final dailyContext = DailyPrayerContext(
    location: Location(
      latitude: 0,
      longitude: 0,
      city: 'من السياق',
      enCity: 'From the context',
    ),
    prayerTimes: cairoToday(),
    date: '15-11-2026',
  );
  final refreshIcon = find.byWidgetPredicate(
    (w) => w is HugeIcon && w.icon == HugeIcons.strokeRoundedRefresh,
  );
  final rotation = find.descendant(
    of: find.byType(HomeAppBar),
    matching: find.byType(RotationTransition),
  );

  setUpAll(() => HydratedBloc.storage = MemStorage());

  setUp(() async {
    await HydratedBloc.storage.clear();
    settings = SettingsCubit();
    location = idleLocation();
    states = StreamController.broadcast();
  });

  tearDown(() async {
    await states.close();
    await settings.close();
  });

  Widget app(String locale) => alertsApp(
    settings: settings,
    locale: locale,
    location: location,
    home: Scaffold(body: HomeAppBar(dailyPrayerContext: dailyContext)),
  );

  Future<void> pumpBar(
    WidgetTester tester,
    LocationState initial, {
    String locale = 'en',
  }) async {
    whenListen(location, states.stream, initialState: initial);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(app(locale));
    await tester.pump(Duration.zero);
  }

  Future<void> tapCity(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('shows city and country from LocationCubit', (tester) async {
    await pumpBar(tester, LocationState(saved: cairo));
    expect(find.text('Cairo, Egypt'), findsOneWidget);
    expect(find.text('From the context'), findsNothing);

    await pumpBar(tester, LocationState(saved: cairo), locale: 'ar');
    expect(find.text('القاهرة، مصر'), findsOneWidget);
  });

  testWidgets('no names shows Your location in Arabic and in English', (
    tester,
  ) async {
    await pumpBar(tester, LocationState(saved: unnamed), locale: 'ar');
    expect(find.text('موقعك'), findsOneWidget);

    await tester.pumpWidget(app('en'));
    await tester.pump(Duration.zero);
    expect(find.text('Your location'), findsOneWidget);
    expect(find.text('موقعك'), findsNothing);
  });

  testWidgets('nothing saved shows Your location', (tester) async {
    await pumpBar(tester, const LocationState());
    expect(find.text('Your location'), findsOneWidget);
  });

  testWidgets('only a country shows the country', (tester) async {
    final countryOnly = Location(
      latitude: 30,
      longitude: 31,
      country: 'مصر',
      enCountry: 'Egypt',
    );
    await pumpBar(tester, LocationState(saved: countryOnly));
    expect(find.text('Egypt'), findsOneWidget);

    await pumpBar(tester, LocationState(saved: countryOnly), locale: 'ar');
    expect(find.text('مصر'), findsOneWidget);
  });

  testWidgets('Arabic falls back to enCity/enCountry when city/country are '
      'empty', (tester) async {
    final englishOnly = Location(
      latitude: 30,
      longitude: 31,
      city: '',
      enCity: 'Cairo',
      enCountry: 'Egypt',
    );
    await pumpBar(tester, LocationState(saved: englishOnly), locale: 'ar');
    expect(find.text('Cairo, Egypt'), findsOneWidget);
  });

  testWidgets('English falls back to the Arabic names when the English ones '
      'are empty', (tester) async {
    final arabicOnly = Location(
      latitude: 30,
      longitude: 31,
      city: 'القاهرة',
      enCity: '',
      country: 'مصر',
    );
    await pumpBar(tester, LocationState(saved: arabicOnly));
    expect(find.text('القاهرة, مصر'), findsOneWidget);
  });

  testWidgets('the icon shows for denied, blocked and serviceOff, not for '
      'unavailable or none', (tester) async {
    for (final issue in [
      LocationIssue.denied,
      LocationIssue.blocked,
      LocationIssue.serviceOff,
    ]) {
      await pumpBar(tester, LocationState(saved: cairo, issue: issue));
      expect(refreshIcon, findsOneWidget, reason: '$issue');
    }
    for (final issue in [LocationIssue.unavailable, null]) {
      await pumpBar(tester, LocationState(saved: cairo, issue: issue));
      expect(refreshIcon, findsNothing, reason: '$issue');
    }
  });

  testWidgets('the icon shows and rotates while a tap runs, even with no '
      'issue', (tester) async {
    final result = Completer<LocationRequestResult>();
    when(() => location.requestAndRefresh()).thenAnswer((_) => result.future);
    await pumpBar(tester, LocationState(saved: cairo));
    expect(refreshIcon, findsNothing);
    expect(rotation, findsNothing);

    await tapCity(tester, 'Cairo, Egypt');

    expect(refreshIcon, findsOneWidget);
    expect(rotation, findsOneWidget);
    final before = tester.widget<RotationTransition>(rotation).turns.value;
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.widget<RotationTransition>(rotation).turns.value,
      isNot(before),
    );

    result.complete(LocationRequestResult.refreshed);
    await tester.pump();
    await tester.pump();

    expect(refreshIcon, findsNothing);
    expect(rotation, findsNothing);
  });

  testWidgets('the whole date and city block is the tap target', (
    tester,
  ) async {
    when(
      () => location.requestAndRefresh(),
    ).thenAnswer((_) async => LocationRequestResult.openedSettings);
    await pumpBar(tester, LocationState(saved: cairo));

    await tester.tapAt(
      tester.getTopLeft(find.byType(HomeAppBar)) + const Offset(40, 3),
    );
    await tester.pump(const Duration(milliseconds: 200));

    verify(() => location.requestAndRefresh()).called(1);
  });

  testWidgets('the refresh icon is 11 px in onSurfaceVariant', (tester) async {
    await pumpBar(
      tester,
      LocationState(saved: cairo, issue: LocationIssue.denied),
    );
    final icon = tester.widget<HugeIcon>(refreshIcon);
    final scheme = Theme.of(tester.element(refreshIcon)).colorScheme;

    expect(icon.size, 11);
    expect(icon.color, scheme.onSurfaceVariant);
  });

  testWidgets('a second tap while one runs asks once', (tester) async {
    final result = Completer<LocationRequestResult>();
    when(() => location.requestAndRefresh()).thenAnswer((_) => result.future);
    await pumpBar(tester, LocationState(saved: cairo));

    await tapCity(tester, 'Cairo, Egypt');
    await tapCity(tester, 'Cairo, Egypt');

    verify(() => location.requestAndRefresh()).called(1);
    result.complete(LocationRequestResult.openedSettings);
    await tester.pump();
    await tester.pump();
  });

  testWidgets('each LocationRequestResult shows its SnackBar; openedSettings '
      'shows none', (tester) async {
    final expected = {
      LocationRequestResult.refreshed: 'Location updated',
      LocationRequestResult.failed: 'Couldn\'t find your location',
      LocationRequestResult.notAllowed: 'Location access is off',
      LocationRequestResult.openedSettings: null,
    };
    for (final MapEntry(key: result, value: message) in expected.entries) {
      when(() => location.requestAndRefresh()).thenAnswer((_) async => result);
      await pumpBar(tester, LocationState(saved: cairo));

      await tapCity(tester, 'Cairo, Egypt');
      await tester.pump();

      if (message == null) {
        expect(find.byType(SnackBar), findsNothing, reason: '$result');
      } else {
        expect(find.text(message), findsOneWidget, reason: '$result');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a filled-in name updates the header', (tester) async {
    await pumpBar(tester, LocationState(saved: unnamed));
    expect(find.text('Your location'), findsOneWidget);

    states.add(LocationState(saved: cairo));
    await tester.idle();
    await tester.pump();

    expect(find.text('Cairo, Egypt'), findsOneWidget);
    expect(find.text('Your location'), findsNothing);
  });

  testWidgets('the city line has the Update location semantics label', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpBar(tester, LocationState(saved: cairo));
    expect(find.bySemanticsLabel(RegExp('Update location')), findsOneWidget);

    await pumpBar(tester, LocationState(saved: cairo), locale: 'ar');
    expect(find.bySemanticsLabel(RegExp('تحديث الموقع')), findsOneWidget);
    handle.dispose();
  });
}
