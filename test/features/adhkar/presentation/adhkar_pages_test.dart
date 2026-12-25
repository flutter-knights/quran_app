import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/app_type.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/usecases/phrase_cuts.dart';
import 'package:quran_app/features/adhkar/presentation/cubit/adhkar_catalog_cubit.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_category_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_favourites_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_hub_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_reading_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/dhikr_tile.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/reading_options_sheet.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/set_name.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_args.dart';

import '../adhkar_fixture.dart';
import 'adhkar_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  final evening = adhkarCategory(AdhkarCategoryId.evening);
  final morning = adhkarCategory(AdhkarCategoryId.morning);
  final afterPrayer = adhkarCategory(AdhkarCategoryId.afterPrayer);

  Finder bigName(AdhkarCategory category) =>
      find.byWidgetPredicate((w) => w is SetName && w.title == category.title);

  Future<void> expectAccessible(WidgetTester tester) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  }

  group('hub', () {
    testWidgets('the set of this time is the big name and starts', (
      tester,
    ) async {
      final harness = AdhkarHarness();
      await harness.pump(tester, const AdhkarHubPage());
      expect(bigName(evening), findsOneWidget);
      expect(find.text('وقتها الآن، ١٢ ذكرًا'), findsOneWidget);
      expect(find.text('أذكار المساء'), findsNothing);
      await tester.tap(find.text('بدء الأذكار'));
      await tester.pumpAndSettle();
      final args = harness.pushed.single.extra! as AdhkarSessionArgs;
      expect(harness.pushed.single.path, AppRouter.adhkarSessionPath);
      expect(args.id, AdhkarCategoryId.evening);
      expect(args.fromHub, isTrue);
    });

    testWidgets('a saved place continues, naming its dhikr', (tester) async {
      final harness = AdhkarHarness();
      harness.progress.moveTo(evening.id, evening.items[6]);
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.text('وقتها الآن، الذكر ٧ من ١٢'), findsOneWidget);
      expect(find.text(evening.items[6].title.ar), findsOneWidget);
      expect(find.text('متابعة الأذكار'), findsOneWidget);
    });

    testWidgets('a finished set returns to its row with a tick', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final harness = AdhkarHarness();
      harness.progress.finish(evening.id);
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.byType(SetName), findsNothing);
      expect(find.text('تمّت'), findsOneWidget);
      expect(
        find.semantics.byLabel('أذكار المساء، من العصر، ٢:٥٥ م، تمّت'),
        findsOne,
      );
      handle.dispose();
    });

    testWidgets('another set left half way shows its place', (tester) async {
      final harness = AdhkarHarness();
      harness.progress.moveTo(morning.id, morning.items[6]);
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.text('الذكر ٧ من ١٣'), findsOneWidget);
    });

    testWidgets('after-prayer adhkar are first for an hour, then the set', (
      tester,
    ) async {
      final harness = AdhkarHarness(now: DateTime(2026, 12, 24, 15, 50));
      await harness.pump(tester, const AdhkarHubPage());
      expect(bigName(afterPrayer), findsOneWidget);
      expect(find.text('أذكار المساء'), findsOneWidget);
      harness.showTime(DateTime(2026, 12, 24, 15, 56));
      await tester.pumpAndSettle();
      expect(bigName(evening), findsOneWidget);
      expect(find.text('أذكار بعد الصلاة'), findsOneWidget);
    });

    testWidgets('after-prayer done leaves the big name to the timed set', (
      tester,
    ) async {
      final harness = AdhkarHarness(now: DateTime(2026, 12, 24, 15, 10));
      harness.progress.finish(afterPrayer.id);
      await harness.pump(tester, const AdhkarHubPage());
      expect(bigName(evening), findsOneWidget);
      expect(find.text('تمّت'), findsOneWidget);
    });

    testWidgets('nothing is due between dhuhr and asr', (tester) async {
      final harness = AdhkarHarness(now: DateTime(2026, 12, 24, 13, 30));
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.byType(SetName), findsNothing);
      expect(find.text('بدء الأذكار'), findsNothing);
    });

    testWidgets('without a location every set is there and both ways to set '
        'one', (tester) async {
      final harness = AdhkarHarness();
      harness.prayers.none();
      harness.location.show(null);
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.textContaining('الموقع غير محدّد'), findsOneWidget);
      expect(find.text('من الفجر'), findsNWidgets(2));
      expect(find.byType(SetName), findsNothing);
      await tester.tap(find.text('تحديد الموقع'));
      await tester.pumpAndSettle();
      expect(harness.location.requests, 1);
      await tester.tap(find.text('اختيار مدينة'));
      await tester.pumpAndSettle();
      expect(harness.pushed.single.path, AppRouter.cityPath);
    });

    testWidgets('times that did not load can be tried again', (tester) async {
      final harness = AdhkarHarness();
      harness.prayers.fail();
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.textContaining('تعذّر'), findsOneWidget);
      await tester.tap(find.text('إعادة المحاولة'));
      expect(harness.prayers.reloads, 1);
    });

    testWidgets('while the times load there is no message', (tester) async {
      final harness = AdhkarHarness();
      harness.prayers.loading();
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.text('أذكار الصباح'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsNothing);
      expect(find.text('تحديد الموقع'), findsNothing);
    });

    testWidgets('times follow the 12 or 24 hour setting', (tester) async {
      final harness = AdhkarHarness();
      harness.settings.updateSettings(isFormat12Hours: true);
      await harness.pump(tester, const AdhkarHubPage());
      expect(find.text('من العشاء، ١٨:٤٥'), findsOneWidget);
      harness.settings.updateSettings(isFormat12Hours: false);
      await tester.pumpAndSettle();
      expect(find.text('من العشاء، ٦:٤٥ م'), findsOneWidget);
    });

    testWidgets('occasions, saved and search open their pages', (tester) async {
      final harness = AdhkarHarness();
      await harness.pump(
        tester,
        const AdhkarHubPage(),
        size: const Size(360, 1700),
      );
      expect(find.text('٢١ دعاءً'), findsOneWidget);
      expect(
        find.textContaining('يضم هذا القسم ما أمكن توثيقه'),
        findsOneWidget,
      );
      await tester.tap(find.text('السفر'));
      await tester.pumpAndSettle();
      expect(harness.pushed.single.path, AppRouter.adhkarCategoryPath);
      expect(harness.pushed.single.extra, AdhkarCategoryId.travel);
      harness.router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('الأذكار المحفوظة'));
      await tester.pumpAndSettle();
      harness.router.pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('بحث'));
      await tester.pumpAndSettle();
      expect(
        [for (final visit in harness.pushed.skip(1)) visit.path],
        [AppRouter.adhkarFavouritesPath, AppRouter.adhkarSearchPath],
      );
    });

    testWidgets('the name breaks before its last word and never inside one', (
      tester,
    ) async {
      final harness = AdhkarHarness();
      String name() => tester
          .widget<Text>(
            find.descendant(
              of: find.byType(SetName),
              matching: find.byType(Text),
            ),
          )
          .data!;
      await harness.pump(tester, const AdhkarHubPage());
      expect(name(), 'أذكار\nالمســـاء');
      await harness.pump(tester, const AdhkarHubPage(), textScale: 2);
      expect(name(), 'أذكار\nالمساء');
      await harness.pump(tester, const AdhkarHubPage(), locale: 'en');
      expect(name(), 'Evening\nadhkar');
    });

    testWidgets('it fits and stays accessible in both languages', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      for (final locale in ['ar', 'en']) {
        for (final (width, scale) in [
          (320.0, 1.3),
          (360.0, 1.0),
          (360.0, 2.0),
        ]) {
          final harness = AdhkarHarness();
          harness.progress
            ..moveTo(evening.id, evening.items[3])
            ..finish(morning.id);
          await harness.pump(
            tester,
            const AdhkarHubPage(),
            size: Size(width, 2600),
            textScale: scale,
            locale: locale,
          );
          expect(tester.takeException(), isNull, reason: '$locale $scale');
          await expectAccessible(tester);
        }
      }
      handle.dispose();
    });
  });

  testWidgets('every page offers a retry when the file cannot be read', (
    tester,
  ) async {
    for (final page in const [
      AdhkarHubPage(),
      AdhkarCategoryPage(id: AdhkarCategoryId.travel),
      AdhkarFavouritesPage(),
      AdhkarReadingPage(args: AdhkarReadingArgs(ids: [], index: 0)),
    ]) {
      final harness = AdhkarHarness();
      harness.catalog.show(const AdhkarCatalogFailed('x'));
      await harness.pump(tester, page);
      expect(find.text('تعذّر فتح الأذكار.'), findsOneWidget);
      await tester.tap(find.text('إعادة المحاولة'));
      expect(harness.catalog.loads, 1);
    }
  });

  group('occasion', () {
    testWidgets('lists its du\'as and opens the one tapped', (tester) async {
      final harness = AdhkarHarness();
      await harness.pump(
        tester,
        const AdhkarCategoryPage(id: AdhkarCategoryId.travel),
      );
      expect(find.byType(DhikrTile), findsNWidgets(5));
      expect(find.text('٥ أدعية'), findsOneWidget);
      await tester.tap(find.text('توديع المسافر'));
      await tester.pumpAndSettle();
      final args = harness.pushed.single.extra! as AdhkarReadingArgs;
      expect(args.index, 2);
      expect(args.ids, hasLength(5));
    });

    testWidgets('a row has first words, a count above one, or its ayat', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await AdhkarHarness().pump(
        tester,
        const AdhkarCategoryPage(id: AdhkarCategoryId.illness),
      );
      expect(find.text('أَسْأَلُ اللَّهَ الْعَظِيمَ…'), findsOneWidget);
      expect(find.text('٧ مرات'), findsNWidgets(2));
      expect(find.text('مرة واحدة'), findsNothing);
      expect(find.text('سورة الفاتحة، ٧ آيات'), findsOneWidget);
      final label = find.semantics
          .byLabel(RegExp('سؤال الشفاء للمريض'))
          .evaluate()
          .single
          .label;
      expect(label.indexOf('أَسْأَلُ'), lessThan(label.indexOf('٧ مرات')));
      handle.dispose();
    });

    testWidgets('it fits 200% text in both languages', (tester) async {
      final handle = tester.ensureSemantics();
      for (final locale in ['ar', 'en']) {
        for (final id in AdhkarCategoryId.values) {
          await AdhkarHarness().pump(
            tester,
            AdhkarCategoryPage(id: id),
            textScale: 2,
            locale: locale,
          );
          expect(tester.takeException(), isNull, reason: '$locale $id');
        }
        await expectAccessible(tester);
      }
      handle.dispose();
    });
  });

  group('saved', () {
    testWidgets('empty says how to add one and leads back', (tester) async {
      await AdhkarHarness().pump(tester, const AdhkarFavouritesPage());
      expect(find.text('لا أذكار محفوظة بعد'), findsOneWidget);
      expect(find.textContaining('زر «حفظ»'), findsOneWidget);
      await tester.tap(find.text('العودة إلى الأذكار'));
      await tester.pumpAndSettle();
      expect(find.text('under'), findsOneWidget);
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
      expect(
        [
          for (final tile in tester.widgetList<DhikrTile>(
            find.byType(DhikrTile),
          ))
            tile.hit.dhikr.id,
        ],
        ['evening-tasbih', 'travel-dua'],
      );
      expect(find.text('أذكار المساء'), findsOneWidget);
      expect(find.text('السفر'), findsOneWidget);
      expect(harness.prefs.state.favourites, contains('removed-later'));
    });

    testWidgets('a removed row comes back to its place', (tester) async {
      final harness = AdhkarHarness();
      harness.prefs
        ..toggleFavourite('travel-dua')
        ..toggleFavourite('evening-tasbih')
        ..toggleFavourite('morning-tasbih');
      final before = harness.prefs.state.favourites;
      await harness.pump(tester, const AdhkarFavouritesPage());
      await tester.tap(
        find
            .byTooltip(
              'إزالة ${dhikr('evening-tasbih').title.ar} من الأذكار المحفوظة',
            )
            .at(1),
      );
      await tester.pumpAndSettle();
      expect(find.byType(DhikrTile), findsNWidgets(2));
      expect(find.text('أُزيل الذكر من الأذكار المحفوظة'), findsOneWidget);
      await tester.tap(find.text('تراجع'));
      await tester.pumpAndSettle();
      expect(harness.prefs.state.favourites, before);
      expect(find.byType(DhikrTile), findsNWidgets(3));
    });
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

    testWidgets('opens at its index with times, note and source', (
      tester,
    ) async {
      await AdhkarHarness().pump(tester, page(1));
      expect(find.text('الدعاء ٢ من ٨'), findsOneWidget);
      expect(find.text('٧ مرات'), findsOneWidget);
      expect(find.text('يُقال عند مريض لم يحضر أجله.'), findsOneWidget);
      expect(find.text('سنن أبي داود ٣١٠٦'), findsOneWidget);
      await AdhkarHarness().pump(tester, page(1), locale: 'en');
      expect(find.text('Du\'a 2 of 8'), findsOneWidget);
      expect(find.text('Seven times'), findsOneWidget);
    });

    testWidgets('once is not written', (tester) async {
      await AdhkarHarness().pump(tester, page(0));
      expect(find.text('مرة واحدة'), findsNothing);
    });

    testWidgets('a swipe turns the page and the dock follows', (tester) async {
      final harness = AdhkarHarness();
      await harness.pump(tester, page(1));
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('الدعاء ٣ من ٨'), findsOneWidget);
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(harness.prefs.state.favourites, ['illness-remove-harm']);
      expect(find.text('محفوظ'), findsOneWidget);
    });

    testWidgets('the buttons lead to the numbers they carry', (tester) async {
      final handle = tester.ensureSemantics();
      await AdhkarHarness().pump(tester, page(0));
      expect(
        tester.getSemantics(find.bySemanticsLabel('السابق')),
        isSemantics(hasEnabledState: true, isEnabled: false),
      );
      await tester.tap(find.text('الدعاء ٢'));
      await tester.pumpAndSettle();
      expect(find.text('الدعاء ٢ من ٨'), findsOneWidget);
      expect(find.bySemanticsLabel('السابق، ١'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('السابق، ١'));
      await tester.pumpAndSettle();
      expect(find.text('الدعاء ١ من ٨'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('one item needs no buttons', (tester) async {
      await AdhkarHarness().pump(
        tester,
        const AdhkarReadingPage(
          args: AdhkarReadingArgs(ids: ['travel-dua'], index: 0),
        ),
      );
      expect(find.text('التالي'), findsNothing);
    });

    testWidgets('a dhikr of a counted set opens the count at itself', (
      tester,
    ) async {
      final harness = AdhkarHarness();
      await harness.pump(
        tester,
        const AdhkarReadingPage(
          args: AdhkarReadingArgs(ids: ['morning-tasbih'], index: 0),
        ),
      );
      final count = find.text('العدّ في أذكار الصباح');
      await tester.ensureVisible(count);
      await tester.tap(count);
      await tester.pumpAndSettle();
      final args = harness.pushed.single.extra! as AdhkarSessionArgs;
      expect(args.id, AdhkarCategoryId.morning);
      expect(args.dhikrId, 'morning-tasbih');
      expect(args.fromHub, isFalse);
    });

    testWidgets('the size sample is one whole phrase, the same at every size', (
      tester,
    ) async {
      final long = [
        for (final category in allAdhkar)
          for (final item in category.items)
            if (item.words.length > 60) item,
      ];
      late StateSetter show;
      var item = long.first;
      final harness = AdhkarHarness();
      await harness.pump(
        tester,
        Scaffold(
          body: StatefulBuilder(
            builder: (_, setState) {
              show = setState;
              return ReadingOptionsSheet(
                dhikr: item,
                counting: false,
                canRestart: false,
              );
            },
          ),
        ),
      );
      for (item in long) {
        show(() {});
        final seen = <String>{};
        final heights = <double>{};
        for (var step = 0; step < 5; step++) {
          harness.prefs.setTextStep(step);
          await tester.pump();
          final sample = find.byWidgetPredicate(
            (w) =>
                w is Text &&
                w.style?.fontFamily == AppType.dhikr.fontFamily &&
                (w.data?.length ?? 0) > 1,
          );
          final words = tester.widget<Text>(sample);
          expect(words.maxLines, isNull);
          seen.add(words.data!);
          heights.add(tester.getSize(find.byType(ReadingOptionsSheet)).height);
          expect(tester.takeException(), isNull, reason: item.id);
        }
        final (:phrases, :clauses) = dhikrCuts(item);
        expect([...phrases, ...clauses], contains(seen.single));
        expect(heights, hasLength(1), reason: item.id);
      }
    });

    testWidgets('its options hold only the text size', (tester) async {
      final handle = tester.ensureSemantics();
      final harness = AdhkarHarness();
      await harness.pump(tester, page(1));
      await tester.tap(find.byTooltip('خيارات القراءة'));
      await tester.pumpAndSettle();
      expect(find.byType(Switch), findsNothing);
      expect(
        tester.getSemantics(find.bySemanticsLabel('الحجم ٢ من ٥')),
        isSemantics(isInMutuallyExclusiveGroup: true, isChecked: true),
      );
      await tester.tap(find.bySemanticsLabel('الحجم ٥ من ٥'));
      expect(harness.prefs.state.textStep, 4);
      handle.dispose();
    });

    testWidgets('it fits landscape and 200% text and stays accessible', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      for (final (size, scale, locale) in [
        (const Size(740, 360), 1.0, 'ar'),
        (const Size(800, 272), 1.3, 'ar'),
        (const Size(360, 640), 2.0, 'ar'),
        (const Size(360, 640), 2.0, 'en'),
      ]) {
        await AdhkarHarness().pump(
          tester,
          page(1),
          size: size,
          textScale: scale,
          locale: locale,
        );
        expect(tester.takeException(), isNull, reason: '$size $locale');
        await expectAccessible(tester);
      }
      handle.dispose();
    });
  });
}
