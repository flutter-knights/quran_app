import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' show Right, unit;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/pages/times/widgets/prayer_time_text.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_style.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/domain/entities/test_adhan_event.dart';
import 'package:quran_app/features/notifications/domain/usecases/cancel_test_adhan.dart';
import 'package:quran_app/features/notifications/domain/usecases/schedule_test_adhan.dart';
import 'package:quran_app/features/notifications/domain/usecases/watch_test_adhan.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/notifications/presentation/cubit/sound_preview_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/test_adhan_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/alert_status_page.dart';
import 'package:quran_app/features/notifications/presentation/pages/alerts_page.dart';
import 'package:quran_app/features/notifications/presentation/pages/prayer_strip_page.dart';
import 'package:quran_app/features/notifications/presentation/pages/test_adhan_page.dart';

import '../../../settings/presentation/settings_harness.dart';

class _Schedule extends Mock implements ScheduleTestAdhan {}

class _Cancel extends Mock implements CancelTestAdhan {}

class _Watch extends Mock implements WatchTestAdhan {}

class _Preview extends MockCubit<SoundPreviewState>
    implements SoundPreviewCubit {}

void main() {
  setUpAll(() async {
    registerFallbackValue(NoParams());
    registerFallbackValue(SystemSettingsTarget.notifications);
    registerFallbackValue(
      const ScheduleTestAdhanParams(
        prayer: PrayerName.fajr,
        alert: PrayerAlert(),
        localeCode: 'ar',
      ),
    );
    await prepareSettings();
  });

  HomeCubits world([ReliabilityStatus? status]) {
    final cubits = HomeCubits(
      reliability: status == null ? null : ReliabilityLoaded(status),
    );
    cubits.settings
      ..updateSettings(isArabic: true)
      ..updatePrayerAlert(
        PrayerName.fajr,
        const PrayerAlert(ringInSilent: true),
      )
      ..updatePrayerAlert(
        PrayerName.asr,
        const PrayerAlert(
          sound: PrayerSound.tone,
          reminderEnabled: true,
          reminderMinutes: 15,
        ),
      );
    when(
      () => cubits.reliability.openSettings(
        any(),
        channel: any(named: 'channel'),
      ),
    ).thenAnswer((_) async => true);
    return cubits;
  }

  final broken = okStatus(
    exactAlarmsAllowed: false,
    batteryUnrestricted: false,
    isXiaomi: true,
  );

  group('alerts', () {
    testWidgets('each prayer shows its time and sound', (tester) async {
      final opened = await tester.pumpSettings(const AlertsPage(), world());
      expect(find.text('التنبيهات تعمل'), findsOneWidget);
      expect(find.text('يرن حتى في الوضع الصامت'), findsOneWidget);
      expect(find.text('نغمة'), findsOneWidget);
      expect(find.text('أذان'), findsNWidgets(4));
      await tester.choose(find.text('التنبيهات تعمل'));
      expect(opened, [AppRouter.alertsReliabilityPath]);
    });

    for (final scale in [1.0, 1.15, 1.3]) {
      testWidgets('each row is whole in English at 360, text $scale', (
        tester,
      ) async {
        final cubits = world();
        cubits.settings.applyAlertToAll(enabled: false);
        await tester.pumpSettings(
          const AlertsPage(),
          cubits,
          locale: 'en',
          textScale: scale,
          size: const Size(360, 1200),
        );
        expect(
          tester.getSize(find.text('No alert').first).height,
          lessThan(26 * scale),
        );
        final times = find.descendant(
          of: find.byType(PrayerTimeText),
          matching: find.byType(RichText),
        );
        expect(times, findsNWidgets(5));
        for (final time in tester.renderObjectList<RenderParagraph>(times)) {
          expect(time.didExceedMaxLines, isFalse);
        }
      });
    }

    testWidgets('a prayer opens its own sheet', (tester) async {
      final preview = _Preview();
      whenListen(
        preview,
        const Stream<SoundPreviewState>.empty(),
        initialState: const SoundPreviewState(),
      );
      sl.registerFactory<SoundPreviewCubit>(() => preview);
      addTearDown(sl.reset);
      await tester.pumpSettings(const AlertsPage(), world());
      await tester.choose(find.text('المغرب'));
      expect(find.byType(BottomSheet), findsOneWidget);
    });

    testWidgets('blocked notifications are said first', (tester) async {
      await tester.pumpSettings(
        const AlertsPage(),
        world(okStatus(notificationsEnabled: false)),
      );
      expect(find.text('التنبيهات تعمل'), findsNothing);
    });

    fitsEverywhere('alerts', AlertsPage.new, world);
  });

  group('alert status', () {
    testWidgets('a missed alert is named with its time', (tester) async {
      await tester.pumpSettings(
        const AlertStatusPage(),
        world(
          okStatus().copyWith(
            missed: [
              MissedAlert(
                prayer: PrayerName.fajr,
                at: DateTime(2026, 12, 25, 5, 15),
              ),
            ],
          ),
        ),
      );
      expect(
        find.text('لم يصل تنبيه الفجر. كان موعده ٥:١٥ ص.'),
        findsOneWidget,
      );
    });

    testWidgets('working offers a test', (tester) async {
      final opened = await tester.pumpSettings(
        const AlertStatusPage(),
        world(),
      );
      expect(find.text('التنبيهات تعمل'), findsOneWidget);
      expect(find.text('يعمل'), findsNWidgets(3));
      await tester.choose(find.text('تجربة الأذان'));
      expect(opened, [AppRouter.testAdhanPath]);
    });

    testWidgets('the first step has the button, the next one waits', (
      tester,
    ) async {
      final cubits = world(broken);
      await tester.pumpSettings(const AlertStatusPage(), cubits);
      expect(find.text('قد يتأخر الأذان'), findsOneWidget);
      expect(find.text('الخطوة ١ من ٢'), findsOneWidget);
      await tester.choose(find.text('فتح الإعداد'));
      verify(
        () => cubits.reliability.openSettings(SystemSettingsTarget.exactAlarm),
      ).called(1);
    });

    testWidgets('what the app cannot read is confirmed by hand', (
      tester,
    ) async {
      final cubits = world(broken);
      await tester.pumpSettings(const AlertStatusPage(), cubits);
      await tester.choose(find.text('التشغيل التلقائي'));
      expect(
        cubits.settings.state.settingsModel.xiaomiAutostartConfirmed,
        isTrue,
      );
      expect(find.text('مؤكَّد باليد'), findsOneWidget);
    });

    testWidgets('an iPhone has no phone settings to check', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await tester.pumpSettings(const AlertStatusPage(), world());
      debugDefaultTargetPlatformOverride = null;
      expect(find.text('المنبهات الدقيقة'), findsNothing);
      expect(find.text('زر الصامت والتركيز'), findsOneWidget);
    });

    fitsEverywhere('status', AlertStatusPage.new, () => world(broken));
  });

  group('strip', () {
    testWidgets('its three switches and its look are stored', (tester) async {
      final cubits = world();
      await tester.pumpSettings(const PrayerStripPage(), cubits);
      await tester.choose(find.text('إظهار الشريط'));
      await tester.choose(find.text('عرض موسّع'));
      await tester.choose(find.text('داكن'));
      final settings = cubits.settings.state.settingsModel;
      expect(settings.isPrayerStripPinned, isTrue);
      expect(settings.stripStyle.expanded, isTrue);
      expect(settings.stripStyle.look, StripLook.dark);
    });

    testWidgets('after Isha the preview names tomorrow', (tester) async {
      final cubits = HomeCubits(day: dayAt(19, 11));
      cubits.settings.updateSettings(isArabic: true);
      await tester.pumpSettings(const PrayerStripPage(), cubits);
      expect(find.text('التالية: الفجر غدًا ٥:١٦ ص'), findsOneWidget);
    });

    testWidgets('an off strip cannot change its look', (tester) async {
      final cubits = world();
      await tester.pumpSettings(const PrayerStripPage(), cubits);
      final before = cubits.settings.state.settingsModel.stripStyle;
      await tester.tap(find.text('داكن'));
      await tester.pump();
      expect(cubits.settings.state.settingsModel.stripStyle, before);
    });

    testWidgets('a blocked strip category is named and can be opened', (
      tester,
    ) async {
      final cubits = world(
        okStatus().copyWith(blockedStripChannel: 'prayer_strip_channel'),
      )..settings.updatePrayerStripPinned(true);
      await tester.pumpSettings(const PrayerStripPage(), cubits);
      expect(find.textContaining('محجوبة في إعدادات الهاتف'), findsOneWidget);
      await tester.choose(find.text('فتح الإعداد'));
      verify(
        () => cubits.reliability.openSettings(
          SystemSettingsTarget.channel,
          channel: 'prayer_strip_channel',
        ),
      ).called(1);
    });

    fitsEverywhere(
      'strip',
      PrayerStripPage.new,
      () => world()..settings.updatePrayerStripPinned(true),
    );
  });

  group('test adhan', () {
    late StreamController<TestAdhanEvent> native;
    late _Schedule schedule;
    late _Cancel cancel;

    setUp(() {
      native = StreamController.broadcast();
      schedule = _Schedule();
      cancel = _Cancel();
      when(() => schedule(any())).thenAnswer((_) async => const Right(unit));
      when(() => cancel(any())).thenAnswer((_) async => const Right(unit));
    });

    tearDown(() => native.close());

    Widget page() => BlocProvider(
      create: (_) {
        final watch = _Watch();
        when(() => watch(any())).thenAnswer((_) => native.stream);
        return TestAdhanCubit(schedule, cancel, watch);
      },
      child: const TestAdhanPage(),
    );

    testWidgets('counts down, sounds and can be stopped', (tester) async {
      await tester.pumpSettings(page(), world());
      expect(find.text('إلغاء التجربة'), findsOneWidget);
      expect(find.textContaining('بعد ٥ ثوانٍ'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(find.textContaining('بعد ٣ ثوانٍ'), findsOneWidget);
      native.add(TestAdhanEvent.playing);
      await tester.pump();
      await tester.pump();
      expect(find.text('إيقاف'), findsOneWidget);
      await tester.tap(find.text('إيقاف'));
      await tester.pump();
      expect(find.text('وصل التنبيه'), findsOneWidget);
      expect(find.text('إعادة التجربة'), findsOneWidget);
    });

    testWidgets('blocked notifications send nothing', (tester) async {
      await tester.pumpSettings(
        page(),
        world(okStatus(notificationsEnabled: false)),
      );
      expect(
        find.text('لن يعمل الأذان: الإشعارات غير مسموحة.'),
        findsOneWidget,
      );
      verifyNever(() => schedule(any()));
    });

    testWidgets('the phone says which category stopped the test', (
      tester,
    ) async {
      final cubits = world();
      final blocked = okStatus().copyWith(
        blockedChannels: const [
          (id: 'prayer_alert_tone_v2', name: 'نغمة الصلاة'),
        ],
      );
      final states = StreamController<ReliabilityState>();
      addTearDown(states.close);
      whenListen(
        cubits.reliability,
        states.stream,
        initialState: ReliabilityLoaded(blocked),
      );
      await tester.pumpSettings(page(), cubits);
      await tester.tap(find.text('المغرب'));
      await tester.pump();
      verify(() => schedule(any())).called(1);
      native.add(TestAdhanEvent.blocked);
      await tester.pump();
      await tester.pump();
      expect(find.text('تنبيه «نغمة الصلاة» محجوب'), findsOneWidget);
      states.add(ReliabilityLoaded(okStatus()));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('محجوب'), findsNothing);
      expect(find.textContaining('غير مسموحة'), findsNothing);
      expect(find.text('إعادة التجربة'), findsOneWidget);
    });

    testWidgets('a blocked category is named and sends nothing', (
      tester,
    ) async {
      final cubits = world(
        okStatus().copyWith(
          blockedChannels: const [
            (id: 'prayer_adhan_channel', name: 'الأذان'),
            (id: 'prayer_alert_tone_v2', name: 'نغمة الصلاة'),
          ],
        ),
      );
      await tester.pumpSettings(page(), cubits);
      expect(find.text('تنبيه «نغمة الصلاة» محجوب'), findsOneWidget);
      await tester.tap(find.text('المغرب'));
      await tester.pump();
      expect(find.text('تنبيه «الأذان» محجوب'), findsOneWidget);
      verifyNever(() => schedule(any()));
    });

    testWidgets('a blocked category no alert uses yet is named too', (
      tester,
    ) async {
      final cubits = world(
        okStatus().copyWith(
          blockedUnusedChannels: const [
            (id: 'prayer_alert_tone_v2', name: 'نغمة الصلاة'),
          ],
        ),
      );
      await tester.pumpSettings(page(), cubits);
      expect(find.text('تنبيه «نغمة الصلاة» محجوب'), findsOneWidget);
      verifyNever(() => schedule(any()));
    });

    testWidgets('fits large text', (tester) async {
      await tester.pumpSettings(
        page(),
        world(),
        textScale: 2,
        size: const Size(360, 1400),
      );
      expect(tester.takeException(), isNull);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('without a location the alerts page still opens', (tester) async {
    final cubits = HomeCubits(day: const PrayerDayState(), saved: null);
    await tester.pumpSettings(const AlertsPage(), cubits);
    expect(tester.takeException(), isNull);
  });
}
