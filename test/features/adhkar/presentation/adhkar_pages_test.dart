import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_category_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_favourites_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_hub_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_reading_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_search_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/dhikr_row.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/set_row.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_args.dart';

import '../adhkar_fixture.dart';
import 'adhkar_harness.dart';

void main() {
  setUpAll(loadAdhkarFonts);

  final evening = adhkarCategory(AdhkarCategoryId.evening);
  final morning = adhkarCategory(AdhkarCategoryId.morning);
  final afterPrayer = adhkarCategory(AdhkarCategoryId.afterPrayer);

  Finder rowOf(AdhkarCategory category) => find.byWidgetPredicate(
    (w) => w is SetRow && w.category.id == category.id,
  );
  Finder within(Finder parent, String text) =>
      find.descendant(of: parent, matching: find.text(text));

  group('hub', () {
    testWidgets('the current set opens into a card that starts it', (
      tester,
    ) async {
      final harness = AdhkarHarness();
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.text('وقتها الآن'), findsOneWidget);
      expect(find.text('البدء'), findsOneWidget);
      expect(find.text('متابعة'), findsNothing);
      await tester.tap(find.text('البدء'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();
      final args = harness.pushed.single.extra! as AdhkarSessionArgs;
      expect(harness.pushed.single.path, AppRouter.adhkarSessionPath);
      expect(args.id, AdhkarCategoryId.evening);
      expect(args.fromHub, isTrue);
      expect(args.moment!.currentSet, AdhkarCategoryId.evening);
    });

    testWidgets('a saved place continues, on its own dhikr', (tester) async {
      final harness = AdhkarHarness();
      harness.progress.moveTo(evening.id, evening.items[3]);
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.text('متابعة'), findsOneWidget);
      expect(find.text('٤ من ١٢'), findsOneWidget);
      expect(find.text(evening.items[3].words), findsOneWidget);
    });

    testWidgets('a finished current set keeps its row and opens no card', (
      tester,
    ) async {
      final harness = AdhkarHarness();
      harness.progress.finish(evening.id);
      await harness.pump(tester, const AdhkarHubPage());
      expect(within(rowOf(evening), 'تمّت'), findsOneWidget);
      expect(find.text('وقتها الآن'), findsNothing);
    });

    testWidgets('a morning set left half way still shows its place', (
      tester,
    ) async {
      final harness = AdhkarHarness();
      harness.progress.moveTo(morning.id, morning.items[6]);
      await harness.pump(tester, const AdhkarHubPage());
      expect(within(rowOf(morning), '٧ من ١٣'), findsOneWidget);
    });

    testWidgets('without prayer times there is a rail, no times and no card', (
      tester,
    ) async {
      final harness = AdhkarHarness();
      harness.prayerDays.days = [];
      await harness.pump(tester, const AdhkarHubPage());
      for (final id in [
        AdhkarCategoryId.waking,
        AdhkarCategoryId.morning,
        AdhkarCategoryId.evening,
        AdhkarCategoryId.sleep,
      ]) {
        expect(rowOf(adhkarCategory(id)), findsOneWidget);
      }
      expect(find.text('الفجر'), findsOneWidget);
      expect(find.text('وقتها الآن'), findsNothing);
      expect(find.textContaining(':'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('rail times follow the 12 or 24 hour setting', (tester) async {
      final harness = AdhkarHarness();
      harness.settings.updateSettings(isFormat12Hours: true);
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.text('١٨:٤٥'), findsOneWidget);
      harness.settings.updateSettings(isFormat12Hours: false);
      await tester.pumpAndSettle();
      expect(find.text('١٨:٤٥'), findsNothing);
      expect(find.textContaining('٠٦:٤٥'), findsOneWidget);
    });

    testWidgets('after-prayer reads «now» for an hour, then goes back', (
      tester,
    ) async {
      final harness = AdhkarHarness(now: DateTime(2026, 12, 24, 12, 50));
      await harness.pump(tester, const AdhkarHubPage());
      expect(within(rowOf(afterPrayer), 'وقتها الآن'), findsOneWidget);
      harness.now = DateTime(2026, 12, 24, 12, 53);
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(within(rowOf(afterPrayer), 'بعد كل صلاة'), findsOneWidget);
    });

    testWidgets('after-prayer finished at 12:20 is still done at 13:30', (
      tester,
    ) async {
      final harness = AdhkarHarness(now: DateTime(2026, 12, 24, 12, 20));
      harness.progress.finish(afterPrayer.id);
      harness.now = DateTime(2026, 12, 24, 13, 30);
      await harness.pump(tester, const AdhkarHubPage());
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(within(rowOf(afterPrayer), 'تمّت'), findsOneWidget);
    });

    testWidgets('an occasion opens its list', (tester) async {
      final harness = AdhkarHarness();
      await harness.pump(
        tester,
        const AdhkarHubPage(),
        size: const Size(360, 1400),
      );
      await tester.tap(find.text('السفر'));
      await tester.pumpAndSettle();
      expect(harness.pushed.single.path, AppRouter.adhkarCategoryPath);
      expect(harness.pushed.single.extra, AdhkarCategoryId.travel);
    });

    testWidgets('it fits 320 px at large text in both languages', (
      tester,
    ) async {
      for (final locale in ['ar', 'en']) {
        for (final scale in [1.3, 2.0]) {
          final harness = AdhkarHarness();
          harness.progress
            ..moveTo(evening.id, evening.items[3])
            ..finish(morning.id);
          await harness.pump(
            tester,
            const AdhkarHubPage(),
            size: const Size(320, 2600),
            textScale: scale,
            locale: locale,
          );
          expect(tester.takeException(), isNull, reason: '$locale $scale');
          for (final id in [AdhkarCategoryId.tasbih, afterPrayer.id]) {
            final title = adhkarCategory(id).title.of(locale);
            final width = tester.getSize(find.text(title)).width;
            final longestWord = title
                .split(' ')
                .map((word) => _wordWidth(tester, title, word))
                .reduce(max);
            expect(width, greaterThanOrEqualTo(longestWord), reason: title);
          }
        }
      }
    });

    testWidgets('occasions go to one column above 1.3', (tester) async {
      double gapAt(String a, String b) =>
          (tester.getTopLeft(find.text(a)).dy -
                  tester.getTopLeft(find.text(b)).dy)
              .abs();
      final harness = AdhkarHarness();
      const size = Size(400, 2600);
      await harness.pump(tester, const AdhkarHubPage(), size: size);
      expect(gapAt('السفر', 'البيت والطعام واللباس'), lessThan(20));
      await harness.pump(
        tester,
        const AdhkarHubPage(),
        size: size,
        textScale: 1.4,
      );
      expect(gapAt('السفر', 'البيت والطعام واللباس'), greaterThan(40));
    });

    testWidgets('a catalogue that fails offers a retry', (tester) async {
      final harness = AdhkarHarness();
      harness.catalog.show(const AdhkarCatalogFailed('تعذّر التحميل'));
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.text('تعذّر التحميل'), findsOneWidget);
      await tester.tap(find.byType(TextButton));
      expect(harness.catalog.loads, 1);
    });
  });

  testWidgets('a category lists its du\'as and opens the one tapped', (
    tester,
  ) async {
    final harness = AdhkarHarness();
    await harness.pump(
      tester,
      const AdhkarCategoryPage(id: AdhkarCategoryId.travel),
    );
    expect(find.byType(DhikrRow), findsNWidgets(5));
    await tester.tap(find.text('توديع المسافر'));
    await tester.pumpAndSettle();
    final args = harness.pushed.single.extra! as AdhkarReadingArgs;
    expect(args.index, 2);
    expect(args.ids, hasLength(5));
  });

  group('favourites', () {
    testWidgets('empty says how to add one', (tester) async {
      await AdhkarHarness().pump(tester, const AdhkarFavouritesPage());
      expect(find.textContaining('بالضغط على القلب'), findsOneWidget);
    });

    testWidgets('newest first, named by category, unknown ids hidden', (
      tester,
    ) async {
      final harness = AdhkarHarness();
      harness.prefs
        ..toggleFavourite('travel-dua')
        ..toggleFavourite('removed-later')
        ..toggleFavourite('evening-tasbih');
      await harness.pump(tester, const AdhkarFavouritesPage());
      final rows = tester.widgetList<DhikrRow>(find.byType(DhikrRow));
      expect(
        [for (final row in rows) (row.dhikr.id, row.caption)],
        [('evening-tasbih', 'أذكار المساء'), ('travel-dua', 'السفر')],
      );
      expect(harness.prefs.state.favourites, contains('removed-later'));
    });
  });

  testWidgets('search lists hits with their category', (tester) async {
    final harness = AdhkarHarness();
    await harness.pump(tester, const AdhkarSearchPage());
    await tester.enterText(find.byType(TextField), 'سيد الاستغفار');
    await tester.pumpAndSettle();
    expect(find.text('أذكار الصباح'), findsOneWidget);
    expect(find.text('أذكار المساء'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ظظظ');
    await tester.pumpAndSettle();
    expect(find.text('لا نتائج لهذا البحث'), findsOneWidget);
  });

  group('reading', () {
    AdhkarReadingPage page(int index) => AdhkarReadingPage(
      args: AdhkarReadingArgs(
        ids: [
          for (final d in adhkarCategory(AdhkarCategoryId.illness).items) d.id,
        ],
        index: index,
      ),
    );

    testWidgets('opens at its index, with the count in words', (tester) async {
      await AdhkarHarness().pump(tester, page(1));
      expect(find.text('٢ من ٨'), findsOneWidget);
      expect(find.text('سبع مرات'), findsOneWidget);
      expect(find.text('سنن أبي داود ٣١٠٦'), findsOneWidget);
    });

    testWidgets('a swipe turns the page and the foot follows', (tester) async {
      final harness = AdhkarHarness();
      await harness.pump(tester, page(1));
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('٣ من ٨'), findsOneWidget);
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(harness.prefs.state.favourites, ['illness-remove-harm']);
      expect(find.text('محفوظ'), findsOneWidget);
    });

    testWidgets('it fits landscape and large text', (tester) async {
      for (final (size, scale) in [
        (const Size(640, 320), 1.0),
        (const Size(320, 560), 2.0),
      ]) {
        await AdhkarHarness().pump(
          tester,
          page(0),
          size: size,
          textScale: scale,
        );
        expect(tester.takeException(), isNull, reason: '$size');
      }
    });
  });
}

double _wordWidth(WidgetTester tester, String title, String word) {
  final text = tester.widget<Text>(find.text(title));
  final painter = TextPainter(
    text: TextSpan(text: word, style: text.style),
    textDirection: TextDirection.ltr,
    textScaler: MediaQuery.textScalerOf(tester.element(find.text(title))),
  )..layout();
  addTearDown(painter.dispose);
  return painter.width;
}
