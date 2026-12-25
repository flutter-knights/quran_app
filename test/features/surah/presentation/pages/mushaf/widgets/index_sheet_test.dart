import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/mushaf_line.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';

import '../../../../../../support/fonts.dart';
import '../../../../../bookmarks/place_fakes.dart';
import '../mushaf_page_harness.dart';

Finder key(String name) => find.byKey(ValueKey(name));

void main() {
  setUpAll(loadAppFonts);
  setUp(setUpMushafHarness);

  group('pageAtFraction', () {
    test('runs from the first page to the last', () {
      expect(pageAtFraction(0), 1);
      expect(pageAtFraction(1), 604);
      expect(pageAtFraction(-3), 1);
      expect(pageAtFraction(9), 604);
      expect(pageAtFraction(pageFraction(294)), 294);
    });

    test('a near tooth catches, a far one does not', () {
      final near = pageFraction(283);
      expect(pageAtFraction(near, catches: [282, 302], reach: .01), 282);
      expect(pageAtFraction(near, catches: [302], reach: .01), 283);
    });
  });

  test('the index holds 240 quarters and 30 juz', () {
    expect(MushafIndex.quarters, hasLength(240));
    expect(MushafIndex.juzPages.first, 1);
    expect(MushafIndex.juzPages.last, 582);
    expect(MushafIndex.juzOn(294), 15);
    expect(MushafIndex.surahOn(76), 3);
    expect(MushafIndex.surahOn(604), 112);
    expect(MushafIndex.juzEnd(15), const AyahIdentifier(surah: 18, ayah: 74));
    expect(MushafIndex.juzOf(const AyahIdentifier(surah: 18, ayah: 10)), 15);
  });

  Future<MushafHarness> open(
    WidgetTester tester, {
    String locale = 'ar',
    double textScale = 1,
    Size size = const Size(360, 780),
  }) async {
    final h = await pumpMushafPage(
      tester,
      const MushafArgs(page: 294),
      locale: locale,
      textScale: textScale,
      size: size,
      places: [
        fasilPlace(FasilSlot.wird, const AyahIdentifier(surah: 18, ayah: 10)),
        fasilPlace(
          FasilSlot.hifz,
          const AyahIdentifier(surah: 67, ayah: 5),
          name: 'حفظ رمضان الأول',
        ),
      ],
    );
    await tester.tap(key('head-title'));
    await tester.pumpAndSettle();
    return h;
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
  }

  bool canGo(WidgetTester tester) =>
      tester.widget<AppButton>(key('index-go')).onPressed != null;

  testWidgets('opens at this place with the list on this surah', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('الكهف، صفحة ٢٩٤'), findsOneWidget);
    expect(find.text('الجزء ١٥'), findsOneWidget);
    expect(find.text('الحالية، صفحة ٢٩٣'), findsOneWidget);
    expect(find.text('١١٠ آيات، مكية'), findsOneWidget);
    expect(canGo(tester), isFalse);
    await tester.tap(find.text('الأجزاء'));
    await tester.pumpAndSettle();
    expect(find.text('الحالية، صفحة ٢٨٢'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('a surah row opens its page as a jump', (tester) async {
    final h = await open(tester);
    await tester.tap(key('index-surah-19'));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 305);
    expect(h.mushaf.state.jumpFrom, 294);
    await closeReader(tester);
  });

  testWidgets('a page number in any digits gives one match', (tester) async {
    final h = await open(tester);
    for (final typed in ['٥٨٢', '582', '۵۸۲', '٥8٢']) {
      await type(tester, typed);
      expect(find.text('النبأ، صفحة ٥٨٢، الجزء ٣٠'), findsOneWidget);
      expect(canGo(tester), isTrue);
      expect(key('index-surah-18'), findsNothing);
    }
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 582);
    await closeReader(tester);
  });

  testWidgets('a surah name gives its page', (tester) async {
    final h = await open(tester);
    await type(tester, 'مريم');
    await tester.tap(key('index-match'));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 305);
    await closeReader(tester);
  });

  testWidgets('a number outside the mushaf says the range', (tester) async {
    final h = await open(tester);
    await type(tester, '٦٠٥');
    expect(find.textContaining('٦٠٤'), findsWidgets);
    expect(canGo(tester), isFalse);
    expect(key('index-surah-18'), findsOneWidget);
    expect(h.mushaf.state.currentPage, 294);
    await closeReader(tester);
  });

  testWidgets('dragging names each place and loads only on release', (
    tester,
  ) async {
    final h = await open(tester);
    final line = tester.getRect(key('mushaf-line'));
    final finger = await tester.startGesture(line.center);
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-30, 0));
    await tester.pump();
    expect(find.text('الكهف، صفحة ٢٩٤'), findsNothing);
    expect(find.text('البقاء في صفحة ٢٩٤'), findsOneWidget);
    expect(key('index-surah-18'), findsNothing);
    expect(h.mushaf.state.currentPage, 294);
    await finger.up();
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, greaterThan(300));
    expect(h.mushaf.state.jumpFrom, 294);
    await closeReader(tester);
  });

  testWidgets('releasing over البقاء leaves the page where it was', (
    tester,
  ) async {
    final h = await open(tester);
    final line = tester.getRect(key('mushaf-line'));
    final finger = await tester.startGesture(line.center);
    await finger.moveBy(const Offset(-30, 0));
    await finger.moveBy(const Offset(-30, 0));
    await tester.pumpAndSettle();
    await finger.moveTo(tester.getCenter(find.text('البقاء في صفحة ٢٩٤')));
    await finger.up();
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 294);
    expect(find.text('الكهف، صفحة ٢٩٤'), findsOneWidget);
    expect(key('index-surah-18'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('a flag on the line opens its page', (tester) async {
    final h = await open(tester);
    expect(find.text('حفظ رمضان ال…'), findsOneWidget);
    await tester.tap(find.text('حفظ رمضان ال…'));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 562);
    await closeReader(tester);
  });

  testWidgets('a screen reader steps the line by one page', (tester) async {
    final handle = tester.ensureSemantics();
    final h = await open(tester);
    final node = find.semantics.byLabel('الموضع في المصحف');
    expect(node, findsOneWidget);
    tester.semantics.performAction(node, SemanticsAction.increase);
    await tester.pumpAndSettle();
    expect(find.text('الكهف، صفحة ٢٩٥'), findsOneWidget);
    expect(h.mushaf.state.currentPage, 294);
    await tester.tap(key('index-go'));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 295);
    handle.dispose();
    await closeReader(tester);
  });

  for (final (locale, scale, size) in [
    ('ar', 2.0, const Size(360, 780)),
    ('en', 2.0, const Size(360, 780)),
    ('en', 1.0, const Size(360, 780)),
    ('ar', 1.0, const Size(780, 360)),
  ]) {
    testWidgets('fits at ${scale}x in $locale on $size', (tester) async {
      await open(tester, locale: locale, textScale: scale, size: size);
      expect(tester.takeException(), isNull);
      await type(tester, '9999');
      expect(tester.takeException(), isNull);
      await type(tester, 'zzz');
      expect(tester.takeException(), isNull);
      expect(key('index-search'), findsOneWidget);
      await closeReader(tester);
    });
  }

  testWidgets('targets are 48 and labelled', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
    await closeReader(tester);
  });
}
