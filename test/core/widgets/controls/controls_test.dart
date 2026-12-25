import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';
import 'package:quran_app/core/widgets/controls/search_field.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';

import '../../../support/app_harness.dart';

class _Gallery extends StatefulWidget {
  const _Gallery();

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final _query = TextEditingController(text: 'رحمة');
  var _on = true;
  var _mode = 0;
  var _count = 10;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeading('تلاوة'),
            AppRow(
              title: 'القارئ',
              value: 'مشاري العفاسي',
              icon: AppIcons.mushaf,
              chevron: true,
              onTap: () {},
            ),
            SwitchRow(
              title: 'متابعة التلاوة',
              subtitle: 'تنتقل الصفحة مع القارئ',
              value: _on,
              onChanged: (v) => setState(() => _on = v),
            ),
            for (final i in [0, 1])
              RadioRow(
                title: 'خيار $i',
                selected: _mode == i,
                onTap: () => setState(() => _mode = i),
              ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: AppSegmented(
                options: const [(0, 'صفحات'), (1, 'تمرير')],
                selected: _mode,
                onChanged: (v) => setState(() => _mode = v),
              ),
            ),
            Wrap(
              children: [
                AppChip('الكل', selected: true, onTap: () {}),
                AppChip('صحيح', selected: false, onTap: () {}),
                const AppTag('مدنية'),
              ],
            ),
            AppStepper(
              value: '$_count',
              decreaseLabel: 'أقل',
              increaseLabel: 'أكثر',
              decrease: _count == 1 ? null : () => setState(() => _count--),
              increase: () => setState(() => _count++),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SearchField(controller: _query, hint: 'ابحث'),
            ),
            AppButton('ابدأ القراءة', onPressed: () {}),
            AppIconButton(AppIcons.search, label: 'بحث', onPressed: () {}),
          ],
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  for (final look in AppLook.values) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('controls are legible and reachable: ${look.name} ×$scale', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpApp(
          const _Gallery(),
          look: look,
          textScale: scale,
          size: const Size(360, 1900),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  }

  testWidgets('the whole switch row toggles and says its state', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpApp(const _Gallery(), size: const Size(360, 1200));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await tester.tap(find.text('متابعة التلاوة'));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect(
      tester.getSemantics(find.byType(SwitchRow)),
      isSemantics(hasToggledState: true, isToggled: false, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('segments stay a bar while they fit and become radio rows', (
    tester,
  ) async {
    final picked = <int>[];
    final rows = find.descendant(
      of: find.byType(AppSegmented<int>),
      matching: find.byType(RadioRow),
    );
    Future<void> pump(List<(int, String)> options) => tester.pumpApp(
      Scaffold(
        body: AppSegmented(
          options: options,
          selected: 0,
          onChanged: picked.add,
        ),
      ),
      textScale: 2,
      size: const Size(360, 700),
    );
    await pump(const [(0, 'صفحات'), (1, 'تمرير')]);
    expect(rows, findsNothing);
    expect(
      tester.getSemantics(find.text('تمرير')),
      isSemantics(value: '٢ من ٢', hasCheckedState: true),
    );
    await pump(const [(0, 'صفحات المصحف'), (1, 'تمرير'), (2, 'نص الآيات')]);
    expect(rows, findsNWidgets(3));
    await tester.tap(find.text('تمرير'));
    expect(picked, [1]);
  });

  testWidgets('the stepper counts and the search field clears', (tester) async {
    await tester.pumpApp(const _Gallery(), size: const Size(360, 1200));
    await tester.tap(find.byTooltip('أكثر'));
    await tester.pumpAndSettle();
    expect(find.text('11'), findsOneWidget);
    expect(find.text('رحمة'), findsOneWidget);
    await tester.tap(find.byTooltip('مسح'));
    await tester.pumpAndSettle();
    expect(find.text('رحمة'), findsNothing);
  });

  test('only the glyphs that point in the reading direction mirror', () {
    for (final icon in [
      AppIcons.back,
      AppIcons.forward,
      AppIcons.next,
      AppIcons.prev,
      AppIcons.undo,
      AppIcons.list,
    ]) {
      expect(icon.mirrors, isTrue);
    }
    for (final icon in [AppIcons.play, AppIcons.search, AppIcons.check]) {
      expect(icon.mirrors, isFalse);
    }
  });

  testWidgets('back mirrors with the language', (tester) async {
    for (final (locale, flipped) in [('ar', true), ('en', false)]) {
      await tester.pumpApp(
        const Scaffold(body: AppIcon(AppIcons.back)),
        locale: locale,
      );
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.byType(AppIcon))) ==
            TextDirection.rtl,
        flipped,
      );
    }
  });

  testWidgets('a long paste is cut to what a search can read', (tester) async {
    final query = TextEditingController();
    addTearDown(query.dispose);
    await tester.pumpApp(
      Scaffold(
        body: SearchField(controller: query, hint: 'ابحث'),
      ),
    );
    await tester.enterText(find.byType(TextField), 'ب' * 6000);
    expect(query.text, hasLength(300));
  });

  for (final look in AppLook.values) {
    testWidgets('a switch that waits is dimmed, on or off: ${look.name}', (
      tester,
    ) async {
      await tester.pumpApp(
        const Scaffold(
          body: SwitchRow(title: 'تذكير', value: true, onChanged: null),
        ),
        look: look,
      );
      final track = Theme.of(
        tester.element(find.byType(Switch)),
      ).switchTheme.trackColor!;
      expect(
        track.resolve({WidgetState.selected, WidgetState.disabled}),
        isNot(track.resolve({WidgetState.selected})),
      );
    });
  }
}
