import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';
import 'package:quran_app/features/qibla/presentation/pages/qibla_page.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/bearing_line.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/calibration_drawing.dart';
import 'package:quran_app/features/qibla/presentation/pages/widgets/qibla_pointer.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

import '../../../../support/app_harness.dart';
import '../../../notifications/presentation/alerts_test_harness.dart'
    show MemStorage;
import '../../qibla_fixtures.dart';

class _MockLocationCubit extends MockCubit<LocationState>
    implements LocationCubit {}

void main() {
  late FakeCompass compass;
  late QiblaCubit cubit;
  late _MockLocationCubit location;
  late StreamController<LocationState> locations;
  late SettingsCubit settings;
  late List<Object?> haptics;

  setUpAll(() async {
    HydratedBloc.storage = MemStorage();
    await loadAppFonts();
  });

  setUp(() {
    compass = FakeCompass();
    cubit = qiblaCubit(compass);
    location = _MockLocationCubit();
    locations = StreamController.broadcast();
    settings = SettingsCubit();
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments);
          }
          return null;
        });
  });

  tearDown(() async {
    await cubit.close();
    await locations.close();
    await settings.close();
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> open(
    WidgetTester tester, {
    Location? saved = cairo,
    LocationIssue? issue,
    bool finding = false,
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = phone,
    bool reduceMotion = false,
    ValueNotifier<bool>? onStage,
  }) async {
    whenListen(
      location,
      locations.stream,
      initialState: LocationState(saved: saved, issue: issue, finding: finding),
    );
    if (saved != null) unawaited(cubit.setLocation(saved));
    await tester.pumpApp(
      onStage == null
          ? const QiblaPage()
          : ValueListenableBuilder(
              valueListenable: onStage,
              builder: (_, enabled, child) =>
                  TickerMode(enabled: enabled, child: child!),
              child: const QiblaPage(),
            ),
      above: (_, app) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: cubit),
          BlocProvider<LocationCubit>.value(value: location),
          BlocProvider.value(value: settings),
        ],
        child: app!,
      ),
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
      reduceMotion: reduceMotion,
    );
    await tester.pump(const Duration(milliseconds: 50));
  }

  Future<void> face(
    WidgetTester tester,
    double turn, {
    double? accuracy = 15,
  }) async {
    compass.send(bearing - turn, accuracy: accuracy);
    await settle(tester);
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    cubit.rest();
    await tester.pump(const Duration(milliseconds: 200));
  }

  String spoken(WidgetTester tester) => tester
      .widgetList<Semantics>(find.byType(Semantics))
      .singleWhere(
        (w) => w.properties.liveRegion == true && w.properties.label != null,
      )
      .properties
      .label!;

  group('words', () {
    testWidgets('waiting shows the facts and no direction', (tester) async {
      await open(tester);
      expect(find.text('١٣٦°، جنوب شرقي'), findsOneWidget);
      expect(find.text('١٢٨٧ كم'), findsOneWidget);
      expect(find.text('القاهرة، مصر'), findsOneWidget);
      expect(find.byType(QiblaPointer), findsOneWidget);
      expect(find.textContaining('تدوير الهاتف'), findsNothing);
      await leave(tester);
    });

    testWidgets('right, left and behind in Arabic', (tester) async {
      await open(tester);
      await face(tester, 40);
      expect(find.text(BigName.stretch('اليمين')), findsOneWidget);
      expect(find.text('تدوير الهاتف ٤٠ درجة حتى يستقيم الخط'), findsOneWidget);
      await face(tester, -8);
      expect(find.text(BigName.stretch('اليسار')), findsOneWidget);
      expect(find.text('تدوير الهاتف ٨ درجات حتى يستقيم الخط'), findsOneWidget);
      await face(tester, 170);
      expect(find.text(BigName.stretch('الخلف')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('the same in English', (tester) async {
      await open(tester, locale: 'en');
      await face(tester, 40);
      expect(find.text('Right'), findsOneWidget);
      expect(
        find.text('Turn the phone 40 degrees until the line is straight'),
        findsOneWidget,
      );
      expect(find.text('136°, south-east'), findsOneWidget);
      expect(find.text('1,287 km'), findsOneWidget);
      expect(find.text('Cairo, Egypt'), findsOneWidget);
      await face(tester, 0);
      expect(find.text('Facing the Qibla'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a missing city name is the current location', (tester) async {
      await open(
        tester,
        saved: Location(latitude: cairo.latitude, longitude: cairo.longitude),
      );
      expect(find.text('الموقع الحالي'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('without permission the saved place is named as the source', (
      tester,
    ) async {
      await open(tester, issue: LocationIssue.denied);
      await face(tester, 40);
      expect(find.text('محسوب من القاهرة، مصر'), findsOneWidget);
      expect(find.text(BigName.stretch('اليمين')), findsOneWidget);
      await leave(tester);
    });
  });

  group('alignment', () {
    testWidgets('one tick per entry', (tester) async {
      await open(tester);
      await face(tester, 40);
      await face(tester, 3);
      await face(tester, -6);
      await face(tester, 1);
      expect(find.text('في اتجاه القبلة'), findsOneWidget);
      expect(haptics, ['HapticFeedbackType.mediumImpact']);
      await face(tester, 20);
      await face(tester, 4);
      expect(haptics, hasLength(2));
      await leave(tester);
    });

    testWidgets('the switch in the settings silences the tick', (tester) async {
      settings.updateHaptics(false);
      await open(tester);
      await face(tester, 0);
      expect(find.text('في اتجاه القبلة'), findsOneWidget);
      expect(haptics, isEmpty);
      settings.updateHaptics(true);
      await leave(tester);
    });
  });

  group('spoken', () {
    testWidgets('side and degrees every 10 degrees, alignment once', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester);
      await face(tester, 40);
      expect(spoken(tester), contains('٤٠ درجة'));
      await face(tester, 33);
      expect(find.textContaining('٣٣ درجة'), findsOneWidget);
      expect(spoken(tester), contains('٤٠ درجة'));
      expect(
        find.bySemanticsLabel(
          'القبلة على بُعد ٣٣ درجة إلى اليمين من اتجاه الهاتف',
        ),
        findsOneWidget,
      );
      await face(tester, 30);
      expect(spoken(tester), startsWith('اليمين'));
      expect(spoken(tester), contains('٣٠ درجة'));
      await face(tester, -25);
      expect(spoken(tester), startsWith('اليسار'));
      await face(tester, 2);
      final facing = spoken(tester);
      expect(facing, startsWith('في اتجاه القبلة'));
      await face(tester, -4);
      expect(spoken(tester), facing);
      handle.dispose();
      await leave(tester);
    });
  });

  group('sensor', () {
    testWidgets('calibration takes the direction away and restarts', (
      tester,
    ) async {
      await open(tester);
      await face(tester, 0);
      await face(tester, 0, accuracy: 45);
      expect(find.text(BigName.stretch('معايرة')), findsOneWidget);
      expect(find.byType(CalibrationDrawing), findsOneWidget);
      expect(find.byType(QiblaPointer), findsNothing);
      expect(find.text('في اتجاه القبلة'), findsNothing);
      final listens = compass.listens;
      await tester.tap(find.text('إعادة تشغيل البوصلة'));
      await settle(tester);
      expect(compass.listens, listens + 1);
      await face(tester, 0);
      expect(find.text('في اتجاه القبلة'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a stopped compass offers a restart', (tester) async {
      await open(tester);
      await face(tester, 40);
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      expect(find.text('توقفت قراءة البوصلة'), findsOneWidget);
      expect(find.text(BigName.stretch('اليمين')), findsNothing);
      expect(find.text('١٣٦°، جنوب شرقي'), findsOneWidget);
      await tester.tap(find.text('إعادة تشغيل البوصلة'));
      await settle(tester);
      expect(find.text('توقفت قراءة البوصلة'), findsNothing);
      await face(tester, 40);
      expect(find.text(BigName.stretch('اليمين')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('no compass: words and degrees, no instruction to turn', (
      tester,
    ) async {
      await open(tester);
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      expect(find.text('لا توجد بوصلة في هذا الهاتف'), findsOneWidget);
      expect(find.text('جنوب شرقي'), findsOneWidget);
      expect(find.text('١٣٦ درجة من الشمال، مع عقارب الساعة'), findsOneWidget);
      expect(find.text('محسوب من'), findsOneWidget);
      expect(find.byType(BearingLine), findsOneWidget);
      expect(find.textContaining('تدوير الهاتف'), findsNothing);
      expect(find.byType(AppButton), findsNothing);
      await leave(tester);
    });

    testWidgets('an iPhone without true north names the permission', (
      tester,
    ) async {
      await open(tester);
      await tester.pump(const Duration(seconds: 4));
      await settle(tester);
      expect(find.text('البوصلة تحتاج إلى إذن الموقع'), findsOneWidget);
      expect(find.text('جنوب شرقي'), findsOneWidget);
      await leave(tester);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('a hidden app leaves the sensor and returns without a stop', (
      tester,
    ) async {
      await open(tester);
      await face(tester, 40);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(compass.isUsed, isFalse);
      await tester.pump(const Duration(minutes: 10));
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump(const Duration(seconds: 1));
      expect(compass.isUsed, isTrue);
      expect(find.text('توقفت قراءة البوصلة'), findsNothing);
      await face(tester, 40);
      expect(find.text(BigName.stretch('اليمين')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a page out of sight leaves the sensor', (tester) async {
      final onStage = ValueNotifier(true);
      addTearDown(onStage.dispose);
      await open(tester, onStage: onStage);
      expect(compass.isUsed, isTrue);
      onStage.value = false;
      await tester.pump();
      expect(compass.isUsed, isFalse);
      onStage.value = true;
      await tester.pump();
      expect(compass.isUsed, isTrue);
      await leave(tester);
    });
  });

  group('location', () {
    testWidgets('a change while the screen is open moves the direction', (
      tester,
    ) async {
      await open(tester);
      await face(tester, 40);
      locations.add(const LocationState(saved: jakarta));
      await settle(tester);
      expect(find.text('جاكرتا، إندونيسيا'), findsOneWidget);
      expect(find.text('٢٩٥°، شمال غربي'), findsOneWidget);
      expect(compass.listens, 1);
      await leave(tester);
    });

    testWidgets('denied: the first button asks, the second opens the cities', (
      tester,
    ) async {
      when(
        () => location.requestAndRefresh(),
      ).thenAnswer((_) async => LocationRequestResult.notAllowed);
      await open(tester, saved: null, issue: LocationIssue.denied);
      expect(find.text('القبلة تحتاج إلى موقع'), findsOneWidget);
      expect(find.text('لا موقع محفوظ'), findsOneWidget);
      expect(compass.listens, 0);
      await tester.tap(find.text('تحديد الموقع'));
      await settle(tester);
      verify(() => location.requestAndRefresh()).called(1);
      expect(find.text('الوصول إلى الموقع متوقف'), findsOneWidget);
      expect(find.text('اختيار مدينة'), findsOneWidget);
      await leave(tester);
    });

    for (final (issue, cause) in [
      (LocationIssue.blocked, 'الوصول إلى الموقع غير مسموح'),
      (LocationIssue.serviceOff, 'خدمة الموقع متوقفة'),
    ]) {
      testWidgets('$issue names the cause and opens the phone settings', (
        tester,
      ) async {
        when(
          () => location.requestAndRefresh(),
        ).thenAnswer((_) async => LocationRequestResult.openedSettings);
        await open(tester, saved: null, issue: issue);
        expect(find.text(cause), findsOneWidget);
        await tester.tap(find.text('فتح إعدادات الهاتف'));
        await settle(tester);
        verify(() => location.requestAndRefresh()).called(1);
        expect(find.byType(SnackBar), findsNothing);
        await leave(tester);
      });
    }

    testWidgets('a found location is confirmed and starts the compass', (
      tester,
    ) async {
      when(() => location.requestAndRefresh()).thenAnswer((_) async {
        locations.add(const LocationState(saved: cairo));
        return LocationRequestResult.refreshed;
      });
      await open(tester, saved: null, issue: LocationIssue.denied);
      await tester.tap(find.text('تحديد الموقع'));
      await settle(tester);
      expect(find.text('تم تحديث الموقع'), findsOneWidget);
      expect(find.text('القاهرة، مصر'), findsOneWidget);
      expect(compass.isUsed, isTrue);
      await leave(tester);
    });

    testWidgets('no fix says so and offers another try', (tester) async {
      await open(tester, saved: null, issue: LocationIssue.unavailable);
      expect(find.text('تعذّر تحديد الموقع'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      expect(find.text('اختيار مدينة'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('while a location is being found a city can be chosen', (
      tester,
    ) async {
      await open(tester, saved: null, finding: true);
      expect(
        tester
            .widgetList<AppButton>(find.byType(AppButton))
            .map((button) => button.loading),
        [true, false],
      );
      locations.add(const LocationState(saved: cairo));
      await settle(tester);
      await face(tester, 40);
      expect(find.text(BigName.stretch('اليمين')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a chosen city comes back to a working compass', (
      tester,
    ) async {
      whenListen(
        location,
        locations.stream,
        initialState: const LocationState(issue: LocationIssue.denied),
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const QiblaPage()),
          GoRoute(
            path: AppRouter.cityPath,
            builder: (_, _) => const Material(child: Text('المدن')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpRouter(
        router,
        above: (_, app) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: cubit),
            BlocProvider<LocationCubit>.value(value: location),
            BlocProvider.value(value: settings),
          ],
          child: app!,
        ),
      );
      await settle(tester);
      await tester.tap(find.text('اختيار مدينة'));
      await settle(tester);
      expect(find.text('المدن'), findsOneWidget);
      locations.add(const LocationState(saved: cairo));
      await settle(tester);
      expect(compass.isUsed, isFalse);
      router.pop();
      await settle(tester);
      expect(compass.isUsed, isTrue);
      await face(tester, 40);
      expect(find.text(BigName.stretch('اليمين')), findsOneWidget);
      await leave(tester);
    });
  });

  group('drawing', () {
    double drawn(WidgetTester tester) =>
        ((tester
                        .widget<CustomPaint>(
                          find.descendant(
                            of: find.byType(QiblaPointer),
                            matching: find.byType(CustomPaint),
                          ),
                        )
                        .painter!
                    as dynamic)
                .angle
                .value
            as double);

    testWidgets('it eases to a new reading without passing it', (tester) async {
      await open(tester);
      await face(tester, 40);
      compass.send(bearing - 80);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(drawn(tester), inExclusiveRange(41, 79));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));
      expect(drawn(tester), closeTo(80, 1e-6));
      await leave(tester);
    });

    testWidgets('it crosses the back the short way', (tester) async {
      await open(tester);
      await face(tester, 170);
      compass.send(bearing + 170);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(drawn(tester).abs(), greaterThan(170));
      await leave(tester);
    });

    testWidgets('reduced motion moves without easing', (tester) async {
      await open(tester, reduceMotion: true);
      compass.send(bearing - 40);
      await tester.pump();
      compass.send(bearing - 80);
      await tester.pump();
      expect(drawn(tester), closeTo(80, 1e-6));
      await leave(tester);
    });

    testWidgets('a reading repaints the drawing alone', (tester) async {
      await open(tester);
      await face(tester, 40);
      final frame = find.byType(QiblaPointer);
      final before = tester.widget(frame);
      compass.send(bearing - 40.3);
      await settle(tester);
      expect(drawn(tester), closeTo(40.3, 1e-6));
      expect(tester.widget(frame), same(before));
      expect(tester.renderObject(frame).isRepaintBoundary, isTrue);
      await leave(tester);
    });
  });

  group('fits', () {
    const states = <String, (double?, double?)>{
      'waiting': (null, 15),
      'turning': (40, 15),
      'behind': (-172, 15),
      'aligned': (0, 15),
      'calibration': (40, 45),
    };
    for (final locale in ['ar', 'en']) {
      for (final (name, scale, size) in [
        ('360 wide', 1.0, phone),
        ('small phone', 1.0, const Size(360, 560)),
        ('large text', 2.0, phone),
        ('landscape', 1.0, const Size(800, 360)),
        ('landscape, large text', 2.0, const Size(800, 360)),
        ('tablet', 1.0, const Size(900, 1200)),
      ]) {
        testWidgets('$locale, $name', (tester) async {
          final handle = tester.ensureSemantics();
          Future<void> check(String state) async {
            expect(tester.takeException(), isNull, reason: state);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
          }

          await open(tester, locale: locale, textScale: scale, size: size);
          for (final MapEntry(key: state, value: (turn, accuracy))
              in states.entries) {
            if (turn != null) await face(tester, turn, accuracy: accuracy);
            await check(state);
          }
          await tester.pump(const Duration(seconds: 4));
          await settle(tester);
          await check('stopped');
          await leave(tester);

          cubit = qiblaCubit(compass = FakeCompass());
          await open(tester, locale: locale, textScale: scale, size: size);
          await tester.pump(const Duration(seconds: 4));
          await settle(tester);
          await check('no compass');
          await leave(tester);

          await open(
            tester,
            saved: null,
            issue: LocationIssue.blocked,
            locale: locale,
            textScale: scale,
            size: size,
          );
          await check('no location');
          await leave(tester);
          handle.dispose();
        });
      }
    }
  });
}
