import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/core/constants/app_theme_choice.dart';
import 'package:quran_app/core/constants/leaf_tap_action.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/constants/mushaf_reading_mode.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';
import 'package:quran_app/features/settings/data/models/settings_model.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/display_sheet.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

import '../../../../../../support/fonts.dart';
import '../mushaf_page_harness.dart';

Finder key(String name) => find.byKey(ValueKey(name));

void main() {
  setUpAll(loadAppFonts);
  setUp(setUpMushafHarness);

  Future<MushafHarness> open(
    WidgetTester tester, {
    FakeSettings? settings,
    String locale = 'ar',
    double textScale = 1,
    Size size = const Size(360, 780),
  }) async {
    final h = await pumpMushafPage(
      tester,
      const MushafArgs(page: 294),
      settings: settings,
      locale: locale,
      textScale: textScale,
      size: size,
    );
    await tester.tap(find.text(locale == 'ar' ? 'العرض' : 'Display'));
    await tester.pumpAndSettle();
    return h;
  }

  SettingsModel model(MushafHarness h) => h.settings.state.settingsModel;

  testWidgets('a paper changes the page and the sheet at once', (tester) async {
    final h = await open(tester);
    expect(find.text('ورق المصحف: كريمي'), findsOneWidget);
    await tester.tap(key('reading-paper-night'));
    await tester.pumpAndSettle();
    expect(model(h).mushafPaper, MushafPaper.night);
    expect(find.text('ورق المصحف: ليلي'), findsOneWidget);
    expect(
      tester.element(key('reading-sheet-body')).furqan.raised,
      MushafPaper.night.colors.controls.raised,
    );
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor,
      MushafPaper.night.colors.background,
    );
    await closeReader(tester);
  });

  testWidgets('automatic follows the look of the app', (tester) async {
    final h = await open(
      tester,
      settings: FakeSettings(theme: AppThemeChoice.dark),
    );
    await tester.tap(key('reading-paper-automatic'));
    await tester.pumpAndSettle();
    expect(model(h).mushafPaper, MushafPaper.automatic);
    expect(find.textContaining('تلقائي'), findsWidgets);
    expect(
      tester.element(key('reading-sheet-body')).furqan.raised,
      MushafPaper.night.colors.controls.raised,
    );
    await closeReader(tester);
  });

  testWidgets('the page stays undimmed behind the sheet', (tester) async {
    await open(tester);
    expect(
      tester
          .widgetList<ModalBarrier>(find.byType(ModalBarrier))
          .every((b) => (b.color?.a ?? 0) == 0),
      isTrue,
    );
    await closeReader(tester);
  });

  testWidgets('brightness moves by 5 and fades the sheet while it moves', (
    tester,
  ) async {
    final h = await open(tester);
    expect(find.text('١٠٠٪'), findsOneWidget);
    final slider = tester.getRect(key('reading-brightness-slider'));
    final finger = await tester.startGesture(
      slider.centerLeft + const Offset(24, 0),
    );
    await finger.moveBy(const Offset(40, 0));
    await tester.pumpAndSettle();
    final faint = tester
        .widgetList<AnimatedOpacity>(
          find.descendant(
            of: key('reading-sheet-body'),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .map((o) => o.opacity);
    expect(faint, everyElement(0));
    expect(key('display-brightness'), findsOneWidget);
    await finger.up();
    await tester.pumpAndSettle();
    final percent = model(h).pageBrightness * 100;
    expect(percent, lessThan(100));
    expect(percent / 5, closeTo((percent / 5).round(), 1e-6));
    expect(key('reader-brightness-scrim'), findsOneWidget);
    await closeReader(tester);
  });

  for (final (locale, percent) in [('ar', '٩٠٪'), ('en', '90%')]) {
    testWidgets('brightness says $percent in $locale', (tester) async {
      await open(
        tester,
        settings: FakeSettings(pageBrightness: .9),
        locale: locale,
      );
      expect(find.text(percent), findsOneWidget);
      expect(
        tester
            .widget<Slider>(key('reading-brightness-slider'))
            .semanticFormatterCallback!(.9),
        percent,
      );
      await closeReader(tester);
    });
  }

  testWidgets('sets the reading mode, the long press and keep awake', (
    tester,
  ) async {
    final h = await open(tester);
    await tester.tap(find.text('تمرير'));
    await tester.pumpAndSettle();
    expect(model(h).readingMode, MushafReadingMode.scroll);
    await tester.tap(find.text('الخيارات'));
    await tester.pumpAndSettle();
    expect(model(h).tapAction, LeafTapAction.options);
    await tester.tap(key('display-keep-awake'));
    await tester.pumpAndSettle();
    expect(model(h).keepScreenOn, isFalse);
    await closeReader(tester);
  });

  testWidgets('landscape explains why it always scrolls', (tester) async {
    await open(tester, size: const Size(780, 360));
    expect(tester.takeException(), isNull);
    final mode = tester.widget<AppSegmented<MushafReadingMode>>(
      key('reading-mode-toggle'),
    );
    expect(mode.onChanged, isNull);
    expect(mode.selected, MushafReadingMode.scroll);
    await closeReader(tester);
  });

  testWidgets('from the settings it shows a piece of the page', (tester) async {
    await pumpMushafPage(tester, const MushafArgs(page: 294));
    final context = tester.element(key('slot-listen'));
    final closed = DisplaySheet.show(context, sample: true);
    await tester.pumpAndSettle();
    expect(key('display-sample'), findsOneWidget);
    expect(tester.takeException(), isNull);
    Navigator.of(tester.element(key('display-sample'))).pop();
    await tester.pumpAndSettle();
    await closed;
    await closeReader(tester);
  });

  for (final locale in ['ar', 'en']) {
    testWidgets('fits at 2x text in $locale', (tester) async {
      await open(tester, locale: locale, textScale: 2);
      expect(tester.takeException(), isNull);
      await closeReader(tester);
    });
  }

  testWidgets('targets are 48 and labelled', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(
      tester.getSemantics(key('reading-paper-cream')),
      isSemantics(label: 'كريمي', isChecked: true),
    );
    handle.dispose();
    await closeReader(tester);
  });
}
