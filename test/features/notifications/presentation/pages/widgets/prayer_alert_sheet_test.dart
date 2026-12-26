import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/notice.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/entities/preview_sound.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_state.dart';
import 'package:quran_app/features/notifications/presentation/cubit/sound_preview_cubit.dart';
import 'package:quran_app/features/notifications/presentation/pages/widgets/prayer_alert_sheet.dart';

import '../../../../home/presentation/home_harness.dart';
import '../../alerts_test_harness.dart' show MemStorage;

class _MockPreview extends MockCubit<SoundPreviewState>
    implements SoundPreviewCubit {}

void main() {
  late _MockPreview preview;

  setUpAll(() async {
    HydratedBloc.storage = MemStorage();
    registerHomeFallbacks();
    registerFallbackValue(PreviewSound.adhan);
    registerFallbackValue(PrayerName.fajr);
    await loadAppFonts();
  });
  setUp(() async {
    await HydratedBloc.storage.clear();
    preview = _MockPreview();
    whenListen(
      preview,
      const Stream<SoundPreviewState>.empty(),
      initialState: const SoundPreviewState(),
    );
    when(() => preview.play(any(), any())).thenAnswer((_) async {});
    when(() => preview.stop()).thenAnswer((_) async {});
    sl.registerFactory<SoundPreviewCubit>(() => preview);
  });
  tearDown(() => sl.unregister<SoundPreviewCubit>());

  Future<HomeCubits> open(
    WidgetTester tester, {
    PrayerAlert alert = const PrayerAlert(),
    PrayerName prayer = PrayerName.fajr,
    bool friday = false,
    HomeCubits? cubits,
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    Size size = const Size(360, 1100),
  }) async {
    final all = cubits ?? HomeCubits();
    all.settings.updatePrayerAlert(prayer, alert);
    await tester.pumpHome(
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () =>
                PrayerAlertSheet.show(context, prayer, friday: friday),
            child: const Text('open'),
          ),
        ),
      ),
      all,
      locale: locale,
      look: look,
      textScale: textScale,
      size: size,
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return all;
  }

  SwitchRow switchTitled(WidgetTester tester, String title) =>
      tester.widget(find.widgetWithText(SwitchRow, title));

  RadioRow choice(WidgetTester tester, String title) =>
      tester.widget(find.widgetWithText(RadioRow, title));

  PrayerAlert stored(
    HomeCubits cubits, [
    PrayerName prayer = PrayerName.fajr,
  ]) => cubits.settings.state.settingsModel.prayerAlerts[prayer]!;

  testWidgets('alert off keeps the choices and makes them inert', (
    tester,
  ) async {
    const alert = PrayerAlert(
      enabled: false,
      sound: PrayerSound.tone,
      reminderEnabled: true,
      reminderMinutes: 10,
    );
    final cubits = await open(tester, alert: alert);
    expect(find.text('بقية الخيارات متوقفة مع التنبيه'), findsOneWidget);
    expect(choice(tester, 'نغمة').selected, isTrue);
    expect(choice(tester, 'نغمة').onTap, isNull);
    expect(switchTitled(tester, 'تذكير قبل الصلاة').value, isTrue);
    expect(switchTitled(tester, 'تذكير قبل الصلاة').onChanged, isNull);
    expect(find.text('تطبيق على كل الصلوات'), findsNothing);
    expect(find.byTooltip('معاينة: أذان'), findsNothing);
    expect(find.textContaining(RegExp('[صم]\$')), findsNothing);
    await tester.tap(find.text('اهتزاز'));
    await tester.pumpAndSettle();
    expect(stored(cubits), alert);
  });

  testWidgets('the switch at the top turns the alert off', (tester) async {
    final cubits = await open(tester);
    await tester.tap(find.widgetWithText(SwitchRow, 'تنبيه وقت الصلاة'));
    await tester.pumpAndSettle();
    expect(stored(cubits).enabled, isFalse);
    verify(() => preview.stop()).called(1);
  });

  testWidgets('ringing in silent mode belongs to the adhan only', (
    tester,
  ) async {
    final cubits = await open(
      tester,
      alert: const PrayerAlert(sound: PrayerSound.tone, ringInSilent: true),
    );
    const title = 'يرن حتى في الوضع الصامت';
    expect(switchTitled(tester, title).value, isFalse);
    expect(switchTitled(tester, title).onChanged, isNull);
    await tester.tap(find.text('أذان'));
    await tester.pumpAndSettle();
    expect(stored(cubits).sound, PrayerSound.adhan);
    expect(switchTitled(tester, title).value, isTrue);
  });

  testWidgets('a chip sets the reminder and the line shows its time', (
    tester,
  ) async {
    final cubits = await open(
      tester,
      alert: const PrayerAlert(reminderEnabled: true),
    );
    await tester.tap(find.text('١٠'));
    await tester.pumpAndSettle();
    expect(stored(cubits).reminderMinutes, 10);
    expect(find.textContaining('٥:٠٥ ص'), findsWidgets);
  });

  testWidgets('without prayer times no clock time is shown', (tester) async {
    await open(
      tester,
      alert: const PrayerAlert(reminderEnabled: true),
      cubits: HomeCubits(day: const PrayerDayState()),
    );
    expect(find.textContaining(RegExp('[٠-٩]:[٠-٩]')), findsNothing);
  });

  testWidgets('the reminder sound opens inside the sheet and back returns', (
    tester,
  ) async {
    final cubits = await open(
      tester,
      alert: const PrayerAlert(reminderEnabled: true),
    );
    await tester.ensureVisible(find.text('صوت التذكير'));
    await tester.tap(find.text('صوت التذكير'));
    await tester.pumpAndSettle();
    expect(find.text('تنبيه وقت الصلاة'), findsNothing);
    await tester.tap(find.text('اهتزاز'));
    await tester.pumpAndSettle();
    expect(stored(cubits).reminderSound, ReminderSound.vibrate);
    await tester.tap(find.byTooltip('رجوع'));
    await tester.pumpAndSettle();
    expect(find.text('تنبيه وقت الصلاة'), findsOneWidget);
  });

  testWidgets('apply to all copies the alert and undo brings the old ones', (
    tester,
  ) async {
    const quiet = PrayerAlert(sound: PrayerSound.silent);
    final cubits = HomeCubits();
    cubits.settings.updatePrayerAlert(PrayerName.isha, quiet);
    await open(
      tester,
      alert: const PrayerAlert(sound: PrayerSound.tone),
      cubits: cubits,
    );
    await tester.ensureVisible(find.text('تطبيق على كل الصلوات'));
    await tester.tap(find.text('تطبيق على كل الصلوات'));
    await tester.pumpAndSettle();
    for (final prayer in alertPrayers) {
      expect(stored(cubits, prayer).sound, PrayerSound.tone);
    }
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(stored(cubits, PrayerName.isha), quiet);
    expect(stored(cubits).sound, PrayerSound.tone);
  });

  testWidgets('play previews the sound of this prayer', (tester) async {
    await open(tester);
    await tester.tap(find.byTooltip('معاينة: أذان'));
    verify(() => preview.play(PreviewSound.adhan, PrayerName.fajr)).called(1);
  });

  testWidgets('blocked notifications are said above the choices', (
    tester,
  ) async {
    await open(
      tester,
      cubits: HomeCubits(
        reliability: ReliabilityLoaded(okStatus(notificationsEnabled: false)),
      ),
    );
    expect(find.text('الإشعارات غير مسموحة في الهاتف'), findsOneWidget);
  });

  group('one blocked category', () {
    HomeCubits blocked() => HomeCubits(
      reliability: ReliabilityLoaded(
        okStatus(
          blockedChannels: const [
            (id: 'prayer_alert_vibrate_v2', name: 'تنبيهات الصلاة (اهتزاز)'),
          ],
        ),
      ),
    );

    testWidgets('is named, with its own page in the phone', (tester) async {
      final cubits = await open(
        tester,
        cubits: blocked(),
        alert: const PrayerAlert(sound: PrayerSound.vibrate),
      );
      expect(find.text('الإشعارات غير مسموحة في الهاتف'), findsNothing);
      expect(
        find.text('تنبيه «تنبيهات الصلاة (اهتزاز)» محجوب'),
        findsOneWidget,
      );
      await tester.tap(find.text('فتح الإعداد'));
      verify(
        () => cubits.reliability.openSettings(
          SystemSettingsTarget.channel,
          channel: 'prayer_alert_vibrate_v2',
        ),
      ).called(1);
    });

    for (final reminds in [true, false]) {
      testWidgets('of reminders is named when the reminder is on: $reminds', (
        tester,
      ) async {
        final cubits = await open(
          tester,
          cubits: HomeCubits(
            reliability: ReliabilityLoaded(
              okStatus(
                blockedChannels: const [
                  (id: 'prayer_reminder_tone_v2', name: 'تذكيرات الصلاة'),
                ],
              ),
            ),
          ),
          alert: PrayerAlert(reminderEnabled: reminds),
        );
        if (!reminds) return expect(find.byType(Notice), findsNothing);
        expect(find.text('تنبيه «تذكيرات الصلاة» محجوب'), findsOneWidget);
        await tester.tap(find.text('فتح الإعداد'));
        verify(
          () => cubits.reliability.openSettings(
            SystemSettingsTarget.channel,
            channel: 'prayer_reminder_tone_v2',
          ),
        ).called(1);
      });
    }

    testWidgets('says nothing where the alert does not use it', (tester) async {
      await open(tester, cubits: blocked());
      expect(find.byType(Notice), findsNothing);
    });
  });

  testWidgets('dhuhr on a Friday is named Jumu’ah', (tester) async {
    await open(tester, prayer: PrayerName.dhuhr, friday: true, locale: 'en');
    expect(find.text('Jumu’ah alert'), findsOneWidget);
  });

  testWidgets('iOS leaves out ringing in silent mode and vibration', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await open(tester, alert: const PrayerAlert(sound: PrayerSound.vibrate));
    expect(find.text('يرن حتى في الوضع الصامت'), findsNothing);
    expect(find.text('اهتزاز'), findsNothing);
    expect(choice(tester, 'بلا صوت').selected, isTrue);
    expect(find.byTooltip('معاينة: أذان'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  for (final locale in ['ar', 'en']) {
    for (final look in AppLook.values) {
      testWidgets('fits a small phone at 200% text ($locale, ${look.name})', (
        tester,
      ) async {
        await open(
          tester,
          alert: const PrayerAlert(reminderEnabled: true, reminderMinutes: 25),
          locale: locale,
          look: look,
          textScale: 2,
          size: const Size(360, 640),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
