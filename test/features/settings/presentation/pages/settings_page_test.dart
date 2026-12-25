import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/quran_playback/domain/entities/recitation_space.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/surah_download/surah_download_state.dart';
import 'package:quran_app/features/settings/presentation/pages/about_page.dart';
import 'package:quran_app/features/settings/presentation/pages/appearance_page.dart';
import 'package:quran_app/features/settings/presentation/pages/method_page.dart';
import 'package:quran_app/features/settings/presentation/pages/settings_page.dart';

import '../settings_harness.dart';
import '../storage_harness.dart' show StorageWorld, mb;

void main() {
  setUpAll(prepareSettings);

  HomeCubits arabic() => HomeCubits()..settings.updateSettings(isArabic: true);

  group('settings', () {
    testWidgets('every row says what is chosen now', (tester) async {
      await tester.pumpSettings(const SettingsPage(), arabic());
      for (final value in [
        'تلقائي',
        'العربية',
        '١٢ ساعة',
        '٥ صلوات، التنبيهات تعمل',
        'الهيئة المصرية العامة للمساحة، تلقائي',
        'مشاري راشد العفاسي',
        'ورق تلقائي',
        '١٠٣ ميغابايت',
        'الإصدار ٢٫٠٫٠',
      ]) {
        expect(find.text(value), findsOneWidget, reason: value);
      }
    });

    testWidgets('storage says nothing it does not know', (tester) async {
      final failed = StorageWorld(recitations: [], books: [], tafsir: 0);
      when(
        () => failed.tafsirSpace(),
      ).thenAnswer((_) async => const Left(CacheFailure('x')));
      await tester.pumpSettings(
        const SettingsPage(),
        arabic(),
        storage: failed,
      );
      expect(find.text('لا تنزيلات بعد'), findsNothing);
    });

    testWidgets('storage never shows a part as the whole', (tester) async {
      final world = StorageWorld(tafsir: 0);
      when(
        () => world.playback.recitationSpaces(),
      ).thenAnswer((_) async => const Left(CacheFailure('x')));
      await tester.pumpSettings(const SettingsPage(), arabic(), storage: world);
      expect(find.textContaining('ميغابايت'), findsNothing);
    });

    testWidgets('storage is measured again when a download ends', (
      tester,
    ) async {
      final world = StorageWorld(recitations: [], books: [], tafsir: 0);
      await tester.pumpSettings(const SettingsPage(), arabic(), storage: world);
      expect(find.text('لا تنزيلات بعد'), findsOneWidget);
      world.downloads.show({'alafasy:18': const SurahDownloading(.4)});
      await tester.pumpAndSettle();
      expect(find.text('لا تنزيلات بعد'), findsNothing);
      when(() => world.playback.recitationSpaces()).thenAnswer(
        (_) async => const Right([
          RecitationSpace(reciter: Reciter.alafasy, surahs: {18: 40 * mb}),
        ]),
      );
      world.downloads.show({'alafasy:18': const SurahDownloaded()});
      await tester.pumpAndSettle();
      expect(find.text('٤٠ ميغابايت'), findsOneWidget);
    });

    testWidgets('each row opens its page', (tester) async {
      final opened = await tester.pumpSettings(const SettingsPage(), arabic());
      for (final (row, path) in [
        ('المظهر', AppRouter.appearancePath),
        ('الأذان والتذكيرات', AppRouter.notificationsPath),
        ('حساب المواقيت', AppRouter.methodPath),
        ('القارئ', AppRouter.settingsRecitersPath),
        ('التنزيلات والمساحة', AppRouter.storagePath),
        ('عن التطبيق', AppRouter.aboutPath),
      ]) {
        await tester.choose(find.text(row));
        expect(opened.last, path);
        await tester.choose(find.byType(BackButton));
      }
    });

    testWidgets('language and time are chosen in a sheet', (tester) async {
      final cubits = arabic();
      await tester.pumpSettings(const SettingsPage(), cubits);
      await tester.choose(find.text('صيغة الوقت'));
      await tester.choose(find.text('٢٤ ساعة'));
      expect(cubits.settings.state.settingsModel.is24HourFormat, isTrue);
      await tester.pumpSettings(const SettingsPage(), cubits);
      await tester.choose(find.text('اللغة'));
      await tester.choose(find.text('English'));
      expect(cubits.settings.state.settingsModel.isArabic, isFalse);
    });

    testWidgets('vibration is one switch', (tester) async {
      final handle = tester.ensureSemantics();
      final cubits = arabic();
      await tester.pumpSettings(const SettingsPage(), cubits);
      await tester.choose(find.text('الاهتزاز'));
      expect(cubits.settings.state.settingsModel.haptics, isFalse);
      expect(
        tester.getSemantics(find.text('الاهتزاز')),
        isSemantics(label: 'الاهتزاز', hasToggledState: true, isToggled: false),
      );
      handle.dispose();
    });

    fitsEverywhere('settings', SettingsPage.new, HomeCubits.new);
  });

  group('appearance', () {
    testWidgets('a look is chosen at once', (tester) async {
      final handle = tester.ensureSemantics();
      final cubits = arabic();
      await tester.pumpSettings(const AppearancePage(), cubits);
      await tester.choose(find.text('ورقي'));
      expect(cubits.settings.state.settingsModel.theme, AppThemeChoice.sepia);
      expect(
        tester.getSemantics(find.text('ورقي')),
        isSemantics(
          hasCheckedState: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a paper chosen by hand no longer follows the look', (
      tester,
    ) async {
      final cubits = arabic();
      await tester.pumpSettings(const AppearancePage(), cubits);
      expect(find.textContaining('يتبع المظهر'), findsOneWidget);
      cubits.settings.updateMushafPaper(MushafPaper.cream);
      await tester.pumpAndSettle();
      expect(find.text('كريمي'), findsOneWidget);
      expect(find.textContaining('يتبع المظهر'), findsNothing);
    });

    fitsEverywhere('appearance', AppearancePage.new, HomeCubits.new);
  });

  group('method', () {
    testWidgets('automatic names the method it chose', (tester) async {
      final cubits = arabic();
      await tester.pumpSettings(const MethodPage(), cubits);
      expect(find.text('الهيئة المصرية العامة للمساحة'), findsNWidgets(2));
      final places = [
        for (final text in ['الحنفي', 'تلقائي', 'رابطة العالم الإسلامي'])
          tester.getTopLeft(find.text(text)).dy,
      ];
      expect(places, [...places]..sort());
      await tester.choose(find.text('أم القرى'));
      expect(
        cubits.settings.state.settingsModel.calculationMethod,
        CalculationMethod.ummAlQura,
      );
      await tester.choose(find.text('الحنفي'));
      expect(cubits.settings.state.settingsModel.asrSchool, AsrSchool.hanafi);
      await tester.choose(find.text('تلقائي'));
      expect(
        cubits.settings.state.settingsModel.calculationMethod,
        CalculationMethod.auto,
      );
    });

    testWidgets('a method that did not load never blames a new place', (
      tester,
    ) async {
      for (final (failure, offline) in [
        (const TimeoutFailure('x'), false),
        (const NetworkFailure('x'), true),
      ]) {
        final cubits = HomeCubits(
          day: dayAt(12, 20, stale: StaleCause.method, failure: failure),
        );
        await tester.pumpSettings(const MethodPage(), cubits);
        expect(find.text('لم تُحدَّث بعد'), findsOneWidget);
        expect(find.textContaining('الموقع الجديد'), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) => w is AppIcon && w.icon == AppIcons.offline,
          ),
          offline ? findsOneWidget : findsNothing,
        );
      }
    });

    fitsEverywhere('method', MethodPage.new, HomeCubits.new);
  });

  group('about', () {
    testWidgets('names the version and every source', (tester) async {
      await tester.pumpSettings(const AboutPage(), arabic());
      for (final source in [
        'الإصدار ٢٫٠٫٠',
        'مشروع تنزيل، tanzil.net',
        'aladhan.com',
        'hadithapi.com',
        'GeoNames، رخصة CC BY 4.0',
      ]) {
        expect(find.text(source), findsOneWidget, reason: source);
      }
    });

    fitsEverywhere('about', AboutPage.new, HomeCubits.new);
  });
}
