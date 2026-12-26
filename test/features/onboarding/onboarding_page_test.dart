import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_request_result.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/onboarding/presentation/pages/onboarding_page.dart';

import '../home/presentation/home_harness.dart';
import '../notifications/presentation/alerts_test_harness.dart' show MemStorage;
import 'package:quran_app/generated/l10n.dart';

class _MockScheduler extends Mock implements PrayerNotificationScheduler {}

void main() {
  late HomeCubits cubits;
  late _MockScheduler scheduler;
  late StreamController<LocationState> places;
  late StreamController<ReliabilityState> alerts;

  setUpAll(() async {
    HydratedBloc.storage = MemStorage();
    registerHomeFallbacks();
    registerFallbackValue(SystemSettingsTarget.notifications);
    await loadAppFonts();
  });

  setUp(() async {
    await HydratedBloc.storage.clear();
    scheduler = _MockScheduler();
    when(
      () => scheduler.requestNotificationsPermission(),
    ).thenAnswer((_) async => true);
    sl.registerSingleton<PrayerNotificationScheduler>(scheduler);
    places = StreamController.broadcast();
    alerts = StreamController.broadcast();
  });
  tearDown(() async {
    await sl.unregister<PrayerNotificationScheduler>();
    await places.close();
    await alerts.close();
  });

  Future<void> pump(
    WidgetTester tester, {
    int step = 0,
    LocationState place = const LocationState(issue: LocationIssue.denied),
    ReliabilityState? status,
    PrayerDayState? day,
    String locale = 'ar',
    String device = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = const Size(360, 720),
  }) async {
    tester.platformDispatcher.localeTestValue = Locale(device);
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    cubits = HomeCubits(day: day);
    cubits.settings
      ..updateSettings(isArabic: locale == 'ar')
      ..updateSetupStep(step);
    whenListen(cubits.location, places.stream, initialState: place);
    whenListen(
      cubits.reliability,
      alerts.stream,
      initialState: status ?? ReliabilityLoaded(okStatus()),
    );
    when(
      () => cubits.location.requestAndRefresh(),
    ).thenAnswer((_) async => LocationRequestResult.notAllowed);
    when(
      () => cubits.reliability.openSettings(any()),
    ).thenAnswer((_) async => true);
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const OnboardingPage()),
        GoRoute(
          path: AppRouter.homePath,
          builder: (_, _) => const Text('home-page'),
        ),
        GoRoute(
          path: AppRouter.cityPath,
          builder: (context, _) => TextButton(
            onPressed: () => context.pop(true),
            child: const Text('a-city'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpRouter(
      router,
      above: (_, app) => cubits.provide(app!),
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Map<PrayerName, PrayerAlert> stored() =>
      cubits.settings.state.settingsModel.prayerAlerts;
  bool finished() => cubits.settings.state.settingsModel.hasCompletedOnboarding;
  Finder line(String label) => find.bySemanticsLabel(label);

  group('language', () {
    for (final (locale, heading) in [
      ('ar', 'حديث اليوم'),
      ('en', 'Hadith of the Day'),
    ]) {
      testWidgets('naming both languages leaves the app in $locale', (
        tester,
      ) async {
        await pump(tester, locale: locale);
        expect(S.current.hadith_of_the_day, heading);
      });
    }

    testWidgets('marks the language of the phone and applies a tap at once', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('لغة الهاتف'), findsOneWidget);
      expect(find.text('Menus and settings in English'), findsOneWidget);
      expect(line('الخطوة ١ من ٣، اللغة العربية'), findsOneWidget);
      await tap(tester, 'English');
      expect(cubits.settings.state.settingsModel.isArabic, isFalse);
    });

    testWidgets('an English phone is marked on the English row', (
      tester,
    ) async {
      await pump(tester, locale: 'en', device: 'en');
      expect(find.text('Device language'), findsOneWidget);
      expect(find.text('لغة الهاتف'), findsNothing);
    });

    testWidgets('a phone in another language marks neither', (tester) async {
      await pump(tester, device: 'fr');
      expect(find.text('لغة الهاتف'), findsNothing);
      expect(find.text('Device language'), findsNothing);
    });

    testWidgets('entering without setup stores no alerts', (tester) async {
      await pump(tester);
      await tap(tester, 'الدخول بلا إعداد');
      expect(stored().values.every((a) => !a.enabled), isTrue);
      expect(finished(), isTrue);
      expect(find.text('home-page'), findsOneWidget);
      verifyNever(() => scheduler.requestNotificationsPermission());
    });
  });

  group('location', () {
    testWidgets('says what is sent, and only the button asks', (tester) async {
      await pump(tester);
      await tap(tester, 'متابعة');
      expect(find.text('ما يُرسل'), findsOneWidget);
      expect(find.text('ما لا يُرسل'), findsOneWidget);
      verifyNever(() => cubits.location.requestAndRefresh());
      await tap(tester, 'تحديد الموقع');
      verify(() => cubits.location.requestAndRefresh()).called(1);
    });

    testWidgets('a refusal offers a city first and can ask again', (
      tester,
    ) async {
      await pump(tester, step: 1);
      await tap(tester, 'تحديد الموقع');
      expect(find.text('لم يُسمح بالوصول إلى الموقع'), findsOneWidget);
      expect(find.text('غير مسموح'), findsOneWidget);
      expect(find.text('تحديد الموقع'), findsOneWidget);
    });

    testWidgets('a permanent refusal points to the phone settings', (
      tester,
    ) async {
      await pump(
        tester,
        step: 1,
        place: const LocationState(issue: LocationIssue.blocked),
      );
      await tap(tester, 'تحديد الموقع');
      verifyNever(() => cubits.location.requestAndRefresh());
      await tap(tester, 'إعدادات الهاتف');
      verify(() => cubits.location.requestAndRefresh()).called(1);
    });

    testWidgets('a location service that is off says so before settings', (
      tester,
    ) async {
      await pump(
        tester,
        step: 1,
        place: const LocationState(issue: LocationIssue.serviceOff),
      );
      await tap(tester, 'تحديد الموقع');
      expect(find.text('خدمة الموقع متوقفة في الهاتف'), findsOneWidget);
      verifyNever(() => cubits.location.requestAndRefresh());
    });

    testWidgets('no fix in time offers another try', (tester) async {
      await pump(
        tester,
        step: 1,
        place: const LocationState(issue: LocationIssue.unavailable),
      );
      await tap(tester, 'تحديد الموقع');
      expect(find.text('تعذّر تحديد الموقع خلال ١٥ ثانية'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });

    testWidgets('the search does not hold setup back', (tester) async {
      await pump(tester, step: 1, place: const LocationState(finding: true));
      expect(find.text('يُحدَّد الآن'), findsOneWidget);
      await tap(tester, 'متابعة');
      expect(find.text('تفعيل الأذان'), findsOneWidget);
      places.add(const LocationState(saved: cairo));
      await tester.pump();
      await tester.pump();
      expect(find.text('القاهرة'), findsOneWidget);
    });

    testWidgets('a found place moves on by itself', (tester) async {
      await pump(tester, step: 1, place: const LocationState(finding: true));
      places.add(const LocationState(saved: cairo));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('تفعيل الأذان'), findsOneWidget);
      expect(line('الخطوة ٣ من ٣، اللغة العربية، الموقع القاهرة'), findsOne);
    });

    testWidgets('a place without a city name is only said to be set', (
      tester,
    ) async {
      await pump(
        tester,
        step: 1,
        place: const LocationState(
          saved: Location(latitude: 30, longitude: 31),
        ),
      );
      expect(find.text('محدَّد'), findsOneWidget);
    });

    testWidgets('not now stops the search', (tester) async {
      await pump(tester, step: 1, place: const LocationState(finding: true));
      await tap(tester, 'ليس الآن');
      verify(() => cubits.location.stopFinding()).called(1);
      expect(find.text('تفعيل الأذان'), findsOneWidget);
    });

    testWidgets('a chosen city moves on', (tester) async {
      await pump(tester, step: 1);
      await tap(tester, 'اختيار مدينة');
      await tap(tester, 'a-city');
      expect(find.text('تفعيل الأذان'), findsOneWidget);
    });
  });

  group('adhan', () {
    testWidgets('allowed: setup ends with the adhan on', (tester) async {
      await pump(tester, step: 2);
      await tap(tester, 'تفعيل الأذان');
      verify(() => scheduler.requestNotificationsPermission()).called(1);
      expect(find.text('home-page'), findsOneWidget);
      expect(
        stored().values.every((a) => a.enabled && a.sound == PrayerSound.adhan),
        isTrue,
      );
    });

    testWidgets('the tone changes the button and is stored', (tester) async {
      await pump(tester, step: 2);
      await tap(tester, 'نغمة');
      await tap(tester, 'تفعيل النغمة');
      expect(stored()[PrayerName.asr]!.sound, PrayerSound.tone);
    });

    testWidgets('a place without a connection says that the times wait', (
      tester,
    ) async {
      const waits = 'الموقع محدَّد. تظهر المواقيت عند توفّر الاتصال.';
      const offline = PrayerDayState(failure: NetworkFailure(''));
      await pump(
        tester,
        step: 2,
        day: offline,
        place: const LocationState(saved: cairo),
      );
      expect(find.textContaining(waits), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await pump(tester, step: 2, day: offline);
      expect(find.textContaining(waits), findsNothing);
    });

    testWidgets('no alert opens no prompt', (tester) async {
      await pump(tester, step: 2);
      await tap(tester, 'بلا تنبيه');
      expect(find.textContaining('سيطلب الهاتف'), findsNothing);
      await tap(tester, 'متابعة');
      verifyNever(() => scheduler.requestNotificationsPermission());
      expect(stored().values.every((a) => !a.enabled), isTrue);
      expect(finished(), isTrue);
    });

    testWidgets('not now stores no alerts', (tester) async {
      await pump(tester, step: 2);
      await tap(tester, 'ليس الآن');
      expect(stored().values.every((a) => !a.enabled), isTrue);
      expect(finished(), isTrue);
    });

    testWidgets('without a place it says when the alerts begin', (
      tester,
    ) async {
      await pump(tester, step: 2);
      expect(find.textContaining('يبدأ التنبيه بعد تحديد الموقع'), findsOne);
      expect(find.text('غير محدَّد'), findsOneWidget);
    });

    testWidgets('not allowed: keeps the choice, then follows the settings', (
      tester,
    ) async {
      await pump(
        tester,
        step: 2,
        status: ReliabilityLoaded(okStatus(notificationsEnabled: false)),
      );
      await tap(tester, 'تفعيل الأذان');
      expect(finished(), isFalse);
      expect(find.text('الإشعارات غير مسموحة'), findsOneWidget);
      expect(find.text('غير مسموح'), findsOneWidget);
      await tap(tester, 'فتح إعدادات الهاتف');
      verify(
        () =>
            cubits.reliability.openSettings(SystemSettingsTarget.notifications),
      ).called(1);
      alerts.add(ReliabilityLoaded(okStatus()));
      await tester.pump();
      await tester.pump();
      expect(find.text('الإشعارات غير مسموحة'), findsNothing);
      expect(find.text('أذان'), findsOneWidget);
      await tap(tester, 'إنهاء الإعداد');
      expect(finished(), isTrue);
      expect(stored().values.every((a) => a.enabled), isTrue);
    });

    testWidgets('exact alarms: opens their page and shows the result', (
      tester,
    ) async {
      await pump(
        tester,
        step: 2,
        status: ReliabilityLoaded(okStatus(exactAlarmsAllowed: false)),
      );
      await tap(tester, 'تفعيل الأذان');
      expect(find.text('المنبهات الدقيقة'), findsOneWidget);
      expect(find.text('غير مسموحة'), findsOneWidget);
      await tap(tester, 'فتح إعدادات الهاتف');
      verify(
        () => cubits.reliability.openSettings(SystemSettingsTarget.exactAlarm),
      ).called(1);
      alerts.add(ReliabilityLoaded(okStatus()));
      await tester.pump();
      await tester.pump();
      expect(find.text('مسموحة'), findsNWidgets(2));
      await tap(tester, 'إنهاء الإعداد');
      expect(finished(), isTrue);
    });

    testWidgets('exact alarms can be left out', (tester) async {
      await pump(
        tester,
        step: 2,
        status: ReliabilityLoaded(okStatus(exactAlarmsAllowed: false)),
      );
      await tap(tester, 'تفعيل الأذان');
      await tap(tester, 'المتابعة بلا هذا الإذن');
      expect(finished(), isTrue);
    });
  });

  testWidgets('back returns one step and the step is remembered', (
    tester,
  ) async {
    await pump(tester, step: 2);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('ما يُرسل'), findsOneWidget);
    expect(cubits.settings.state.settingsModel.setupStep, 1);
    await tester.tap(find.byTooltip('رجوع'));
    await tester.pump();
    expect(find.text('لغة الهاتف'), findsOneWidget);
    expect(cubits.settings.state.settingsModel.setupStep, 0);
  });

  for (final locale in ['ar', 'en']) {
    for (final look in AppLook.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('every step fits 360 ($locale, ${look.name}, $scale)', (
          tester,
        ) async {
          for (final (step, place) in const [
            (0, LocationState()),
            (1, LocationState()),
            (1, LocationState(finding: true)),
            (2, LocationState(saved: cairo)),
          ]) {
            await pump(
              tester,
              step: step,
              place: place,
              locale: locale,
              look: look,
              textScale: scale,
              size: const Size(360, 640),
            );
            expect(tester.takeException(), isNull, reason: '$step');
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
            await tester.pumpWidget(const SizedBox());
          }
        });
      }
    }
  }
}
