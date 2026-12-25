import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/widgets/continue_block.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

import '../../../../../support/fonts.dart';
import '../mushaf/mushaf_page_harness.dart';
import 'mushaf_tab_harness.dart';

AyahIdentifier id(int s, int a) => AyahIdentifier(surah: s, ayah: a);
Finder key(String name) => find.byKey(ValueKey(name));

final last = LastRead(
  page: 294,
  ayah: id(18, 10),
  updatedAt: DateTime(2026, 12, 25, 5, 40),
);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

MushafArgs argsOf(TabHarness h) => h.pushed.last.$2! as MushafArgs;

AppButtonKind continueKind(WidgetTester tester) =>
    tester.widget<AppButton>(key('continue-reading')).kind;

Rect juzView(WidgetTester tester) => tester.getRect(
  find
      .ancestor(of: key('juz-30'), matching: find.byType(SingleChildScrollView))
      .first,
);

void main() {
  setUpAll(loadAppFonts);
  setUp(setUpMushafHarness);

  group('السور', () {
    testWidgets('leads with the place and lists around its surah', (
      tester,
    ) async {
      final h = await pumpMushafTab(tester, last: last);
      expect(
        find.descendant(
          of: find.byType(BigName),
          matching: find.textContaining('الكهف', findRichText: true),
        ),
        findsWidgets,
      );
      expect(find.byType(MushafLines), findsOneWidget);
      expect(find.text('الآية ١٠'), findsOneWidget);
      expect(find.text('صفحة ٢٩٤، الجزء ١٥'), findsOneWidget);
      expect(find.text('موضع القراءة، الآية ١٠ من ١١٠'), findsOneWidget);
      expect(key('surah-18').hitTestable(), findsOneWidget);
      expect(continueKind(tester), AppButtonKind.solid);
      await tap(tester, key('continue-reading'));
      expect(h.pushed.last.$1, AppRouter.mushafPath);
      expect(argsOf(h).page, 294);
      expect(argsOf(h).origin, MushafOrigin.normal);
    });

    testWidgets('a page without an ayah leads with its first ayah', (
      tester,
    ) async {
      await pumpMushafTab(tester, last: const LastRead(page: 76));
      expect(tester.widget<BigName>(find.byType(BigName)).name, 'آل عمران');
      expect(
        tester.widget<MushafLines>(find.byType(MushafLines)).ayah,
        id(3, 195),
      );
      expect(find.text('صفحة ٧٦'), findsOneWidget);
      expect(find.text('موضع القراءة، صفحة ٧٦'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ContinueBlock),
          matching: find.text('الجزء ٤'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byWidgetPredicate(
            (w) => w is ColoredBox && w.color == FurqanColors.light.sunken,
          ),
          matching: key('surah-3'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('near the end the list still fills its room', (tester) async {
      final h = await pumpMushafTab(
        tester,
        last: LastRead(page: 604, ayah: id(114, 1)),
      );
      void full() {
        final view = tester.getRect(find.byType(CustomScrollView));
        final last = tester.getRect(key('surah-114'));
        expect(last.bottom, closeTo(view.bottom, 3));
        expect(key('surah-111').hitTestable(), findsOneWidget);
      }

      full();
      await tester.drag(key('surah-114'), const Offset(0, -80));
      await tester.pumpAndSettle();
      full();
      expect(h.reselect.scrollToTop(), isTrue);
      await tester.pumpAndSettle();
      expect(key('surah-1').hitTestable(), findsOneWidget);
    });

    testWidgets('a row a little before the end opens near the top', (
      tester,
    ) async {
      await pumpMushafTab(
        tester,
        last: LastRead(page: 601, ayah: id(105, 1)),
        size: const Size(360, 640),
      );
      final view = tester.getRect(find.byType(CustomScrollView));
      expect(tester.getTopLeft(key('surah-103')).dy, closeTo(view.top, 3));
    });

    testWidgets('a surah opens as a jump', (tester) async {
      final h = await pumpMushafTab(tester, last: last);
      await tap(tester, key('surah-19'));
      expect(argsOf(h).page, 305);
      expect(argsOf(h).openedSurah, 19);
      expect(argsOf(h).origin, MushafOrigin.jump);
    });

    testWidgets('play recites the whole surah and marks it red', (
      tester,
    ) async {
      final h = await pumpMushafTab(tester, last: last);
      await tap(tester, key('surah-play-19'));
      expect(h.playback.playRanges, [(id(19, 1), id(19, 98))]);
      expect(find.text('تُتلى الآن، الآية ١'), findsOneWidget);
      expect(continueKind(tester), AppButtonKind.tonal);
      final red = find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration! as BoxDecoration).color == FurqanColors.light.now,
      );
      expect(red, findsOneWidget);
      expect(h.pushed, isEmpty);
      h.playback.push(
        h.playback.state.copyWith(isPlaying: false, isPaused: true),
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('التلاوة عند الآية ١'), findsOneWidget);
      expect(red, findsNothing);
    });

    testWidgets('scrolling by hand folds the place to one row', (tester) async {
      final h = await pumpMushafTab(tester, last: last);
      final list = tester.getTopLeft(key('surah-19')).dy;
      expect(list, greaterThan(300));
      await tester.drag(key('surah-18'), const Offset(0, -120));
      await tester.pumpAndSettle();
      expect(find.byType(BigName), findsNothing);
      expect(find.byType(MushafLines), findsNothing);
      expect(key('continue-reading'), findsOneWidget);
      expect(find.textContaining('الآية ١٠، صفحة ٢٩٤'), findsOneWidget);
      expect(h.reselect.scrollToTop(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(BigName), findsOneWidget);
      expect(key('surah-1'), findsOneWidget);
    });

    testWidgets('the first run starts at the beginning', (tester) async {
      final h = await pumpMushafTab(tester);
      expect(find.text('أول المصحف'), findsOneWidget);
      expect(find.text('صفحة ١، ٧ آيات'), findsOneWidget);
      expect(key('surah-1'), findsOneWidget);
      await tap(tester, find.text('بدء القراءة'));
      expect(argsOf(h).page, 1);
    });

    testWidgets('loading keeps the tabs and the place', (tester) async {
      await pumpMushafTab(
        tester,
        last: last,
        surahs: FlakySurahs(waiting: true),
      );
      expect(find.byType(SkeletonRows), findsOneWidget);
      expect(key('continue-reading'), findsOneWidget);
      await tester.tap(find.text('الأجزاء'));
      await tester.pumpAndSettle();
      expect(key('juz-15'), findsOneWidget);
    });

    testWidgets('a failed list offers a retry and still opens the page', (
      tester,
    ) async {
      final h = await pumpMushafTab(
        tester,
        last: last,
        surahs: FlakySurahs(failing: true),
      );
      expect(find.text('تعذّر عرض السور'), findsOneWidget);
      expect(key('continue-reading'), findsOneWidget);
      h.surahs.failing = false;
      await tap(tester, key('surahs-retry'));
      expect(key('surah-18'), findsOneWidget);
    });
  });

  group('الأجزاء', () {
    testWidgets('the juz of the place is open at its quarter', (tester) async {
      final h = await pumpMushafTab(tester, last: last);
      await tap(tester, find.text('الأجزاء'));
      expect(find.text('الحزب ٣٠'), findsOneWidget);
      expect(find.text('ربع الحزب'), findsNWidgets(2));
      expect(find.text('نصف الحزب'), findsNWidgets(2));
      expect(find.text('ثلاثة أرباع الحزب'), findsNWidgets(2));
      expect(find.textContaining('موضع القراءة، الكهف ١٠'), findsOneWidget);
      await tap(tester, key('quarter-18:17'));
      expect(argsOf(h).page, 295);
      expect(argsOf(h).focusAyah, id(18, 17));
      expect(argsOf(h).origin, MushafOrigin.jump);
    });

    testWidgets('follows the reading into the next juz', (tester) async {
      final h = await pumpMushafTab(tester, last: last);
      await tap(tester, find.text('الأجزاء'));
      expect(find.text('الحزب ٣٠'), findsOneWidget);
      h.repo.changes.add(LastRead(page: 302, ayah: id(18, 80)));
      await tester.pumpAndSettle();
      expect(find.text('الحزب ٣٠'), findsNothing);
      expect(find.text('الحزب ٣١'), findsOneWidget);
      expect(find.textContaining('موضع القراءة، الكهف ٨٠'), findsOneWidget);
      expect(key('juz-16').hitTestable(), findsOneWidget);
    });

    for (final reduce in [true, false]) {
      testWidgets('follows it under the reader and under the other tab'
          '${reduce ? '' : ', with motion'}', (tester) async {
        final h = await pumpMushafTab(tester, last: last, reduceMotion: reduce);
        await tap(tester, find.text('الأجزاء'));
        final top = juzView(tester).top;
        expect(tester.getTopLeft(key('juz-15')).dy, closeTo(top, 1));
        await tap(tester, key('juz-15'));
        expect(h.pushed, isNotEmpty);
        h.repo.changes.add(LastRead(page: 302, ayah: id(18, 80)));
        await tester.pumpAndSettle();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(tester.getTopLeft(key('juz-16')).dy, closeTo(top, 1));
        await tap(tester, find.text('السور'));
        h.repo.changes.add(LastRead(page: 330, ayah: id(21, 80)));
        await tester.pumpAndSettle();
        await tap(tester, find.text('الأجزاء'));
        expect(tester.getTopLeft(key('juz-17')).dy, closeTo(top, 1));
      });
    }

    testWidgets('a juz opens under its own row, wherever it is', (
      tester,
    ) async {
      await pumpMushafTab(tester, last: last);
      await tap(tester, find.text('الأجزاء'));
      await tester.drag(key('juz-15'), const Offset(0, 300));
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(key('juz-12'));
      await tap(tester, key('juz-toggle-12'));
      expect(tester.getTopLeft(key('juz-12')), before);
      await tap(tester, key('juz-toggle-12'));
      expect(tester.getTopLeft(key('juz-12')), before);
    });

    testWidgets('the last juz has rows above it', (tester) async {
      await pumpMushafTab(tester, last: LastRead(page: 604, ayah: id(114, 1)));
      await tap(tester, find.text('الأجزاء'));
      expect(key('juz-29').hitTestable(), findsOneWidget);
      expect(find.textContaining('موضع القراءة').hitTestable(), findsOneWidget);
    });

    for (final size in [const Size(360, 800), const Size(800, 1200)]) {
      testWidgets('near the end the list fills its room on $size', (
        tester,
      ) async {
        await pumpMushafTab(
          tester,
          last: LastRead(page: 604, ayah: id(114, 1)),
          size: size,
        );
        await tap(tester, find.text('الأجزاء'));
        final end = tester.getRect(
          find.byWidgetPredicate((w) => '${w.key}'.contains('quarter-')).last,
        );
        final view = juzView(tester);
        expect(end.bottom, closeTo(view.bottom, 12));
      });
    }

    for (final (page, juz) in [(422, 22), (442, 23), (582, 30)]) {
      testWidgets('closing juz $juz leaves no gap under the last one', (
        tester,
      ) async {
        await pumpMushafTab(
          tester,
          last: LastRead(page: page),
          size: const Size(360, 900),
        );
        await tap(tester, find.text('الأجزاء'));
        await tap(tester, key('juz-toggle-$juz'));
        final view = juzView(tester);
        expect(tester.getRect(key('juz-30')).bottom, closeTo(view.bottom, 3));
        expect(key('juz-toggle-$juz').hitTestable(), findsOneWidget);
      });
    }

    testWidgets('one juz is open at a time and a tap opens its page', (
      tester,
    ) async {
      final h = await pumpMushafTab(tester);
      await tap(tester, find.text('الأجزاء'));
      expect(find.text('الحزب ١'), findsNothing);
      await tap(tester, key('juz-toggle-2'));
      expect(find.text('الحزب ٣'), findsOneWidget);
      await tap(tester, key('juz-toggle-1'));
      expect(find.text('الحزب ١'), findsOneWidget);
      expect(find.text('الحزب ٣'), findsNothing);
      await tap(tester, key('juz-toggle-1'));
      expect(find.text('الحزب ١'), findsNothing);
      await tap(tester, key('juz-3'));
      expect(argsOf(h).page, 42);
      expect(argsOf(h).origin, MushafOrigin.jump);
    });

    testWidgets('the arrow says whether it is open', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpMushafTab(tester);
      await tap(tester, find.text('الأجزاء'));
      expect(
        tester.getSemantics(key('juz-toggle-1')),
        isSemantics(
          tooltip: 'عرض أرباع الجزء ١',
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      handle.dispose();
    });
  });

  testWidgets('a swipe moves between the tabs', (tester) async {
    await pumpMushafTab(tester, last: last);
    await tester.fling(key('surah-19'), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(key('juz-15'), findsOneWidget);
  });

  testWidgets('the icons open the downloads and the search', (tester) async {
    final h = await pumpMushafTab(tester, last: last);
    await tap(tester, key('mushaf-search'));
    expect(h.pushed.last, (AppRouter.searchPath, null));
    await pumpMushafTab(tester, last: last).then((h) async {
      await tap(tester, key('mushaf-downloads'));
      expect(h.pushed.last, (AppRouter.recitationsPath, null));
    });
  });

  for (final (locale, scale, size) in [
    ('ar', 2.0, const Size(360, 800)),
    ('en', 2.0, const Size(360, 800)),
    ('en', 1.0, const Size(360, 800)),
    ('ar', 1.0, const Size(800, 360)),
    ('ar', 1.3, const Size(800, 272)),
    ('en', 2.0, const Size(800, 272)),
  ]) {
    testWidgets('fits at ${scale}x in $locale on $size', (tester) async {
      final h = await pumpMushafTab(
        tester,
        last: last,
        locale: locale,
        textScale: scale,
        size: size,
      );
      expect(tester.takeException(), isNull);
      h.playback.recite(id(18, 4));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tap(tester, find.text(locale == 'ar' ? 'الأجزاء' : 'Juz'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('targets are 48 and labelled', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpMushafTab(tester, last: last);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await tap(tester, find.text('الأجزاء'));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
