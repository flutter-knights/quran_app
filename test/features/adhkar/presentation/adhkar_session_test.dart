import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/utils/screen_wake.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_moment.dart';
import 'package:quran_app/features/adhkar/domain/entities/set_progress.dart';
import 'package:quran_app/features/adhkar/presentation/pages/adhkar_session_page.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/counting_zone.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/dhikr_leaf.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/dhikr_row.dart';
import 'package:quran_app/features/adhkar/presentation/pages/widgets/dhikr_text.dart';
import 'package:quran_app/features/adhkar/presentation/utils/adhkar_args.dart';

import '../adhkar_fixture.dart';
import 'adhkar_harness.dart';

class RecordingWake extends ScreenWake {
  final calls = <bool>[];

  @override
  Future<void> set(bool on) async => calls.add(on);
}

const ms = Duration(milliseconds: 1);

void main() {
  setUpAll(loadAdhkarFonts);

  final evening = adhkarCategory(AdhkarCategoryId.evening);
  final tasbih = adhkarCategory(AdhkarCategoryId.tasbih);
  final afterPrayer = adhkarCategory(AdhkarCategoryId.afterPrayer);
  final zone = find.byType(CountingZone);

  Future<AdhkarHarness> open(
    WidgetTester tester,
    AdhkarCategory category, {
    int at = 0,
    bool fromHub = true,
    AdhkarMoment? moment,
    ScreenWake? wake,
    Size size = const Size(360, 740),
    double textScale = 1,
    String locale = 'ar',
    MediaQueryData Function(MediaQueryData)? media,
    void Function(AdhkarHarness)? before,
  }) async {
    final harness = AdhkarHarness();
    if (at > 0) harness.progress.moveTo(category.id, category.items[at]);
    before?.call(harness);
    await harness.pump(
      tester,
      AdhkarSessionPage(
        args: AdhkarSessionArgs(
          id: category.id,
          fromHub: fromHub,
          moment: moment,
        ),
        screenWake: wake ?? RecordingWake(),
      ),
      size: size,
      textScale: textScale,
      locale: locale,
      media: media,
    );
    return harness;
  }

  Future<void> tapZone(WidgetTester tester, [int times = 1]) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(zone);
      await tester.pump(ms * 16);
    }
  }

  Future<void> rest(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 80; i++) {
      await tester.pump(ms * 16);
    }
  }

  int firstWhere(AdhkarCategory category, bool Function(int index) test) =>
      [for (var i = 0; i < category.items.length; i++) i].firstWhere(test);

  int countOf(AdhkarHarness harness, AdhkarCategory category, int index) =>
      harness.progress.state[category.id]?.countOf(category.items[index]) ?? 0;

  final beforeOnce = firstWhere(
    evening,
    (i) =>
        i + 1 < evening.items.length &&
        evening.items[i].count == 100 &&
        evening.items[i + 1].count == 1,
  );
  final threes = firstWhere(
    evening,
    (i) =>
        i > 0 &&
        i + 1 < evening.items.length &&
        evening.items[i].count == 3 &&
        evening.items[i - 1].count > 1,
  );

  group('counting', () {
    testWidgets('a hundred taps and six more leave the next one-time dhikr', (
      tester,
    ) async {
      final harness = await open(tester, evening, at: beforeOnce);
      await tapZone(tester, 100);
      expect(countOf(harness, evening, beforeOnce), 100);
      for (var i = 0; i < 6; i++) {
        await tester.pump(ms * 350);
        await tester.tap(zone);
      }
      await rest(tester);
      expect(countOf(harness, evening, beforeOnce + 1), 0);
      expect(
        find.text(_position(beforeOnce + 2, evening.items.length)),
        findsOneWidget,
      );
    });

    testWidgets('33, 33, 34 keep moving under taps every 350 ms', (
      tester,
    ) async {
      final start = firstWhere(
        afterPrayer,
        (i) => afterPrayer.items[i].count == 33,
      );
      final harness = await open(tester, afterPrayer, at: start);
      for (var i = 0; i < 110; i++) {
        await tester.tap(zone);
        for (var frame = 0; frame < 7; frame++) {
          await tester.pump(ms * 50);
        }
      }
      expect(countOf(harness, afterPrayer, start), 33);
      expect(countOf(harness, afterPrayer, start + 1), 33);
      expect(countOf(harness, afterPrayer, start + 2), greaterThan(30));
      await rest(tester);
    });

    testWidgets('a finger that travels does not count', (tester) async {
      final harness = await open(tester, evening, at: beforeOnce);
      final finger = await tester.startGesture(tester.getCenter(zone));
      await finger.moveBy(const Offset(60, 0));
      await finger.up();
      await tester.pump();
      expect(countOf(harness, evening, beforeOnce), 0);
    });

    testWidgets('a finger held across the page turn does not count', (
      tester,
    ) async {
      final harness = await open(tester, evening, at: beforeOnce);
      await tapZone(tester, 100);
      final finger = await tester.startGesture(tester.getCenter(zone));
      await rest(tester);
      await finger.up();
      await tester.pumpAndSettle();
      expect(
        find.text(_position(beforeOnce + 2, evening.items.length)),
        findsOneWidget,
      );
      expect(countOf(harness, evening, beforeOnce + 1), 0);
    });

    testWidgets('two fingers count twice', (tester) async {
      final harness = await open(tester, evening, at: beforeOnce);
      final at = tester.getCenter(zone);
      final one = await tester.startGesture(at, pointer: 21);
      final two = await tester.startGesture(
        at + const Offset(50, 0),
        pointer: 22,
      );
      await two.up();
      await one.up();
      await tester.pump();
      expect(countOf(harness, evening, beforeOnce), 2);
      await tester.pumpAndSettle();
    });

    testWidgets('a finished repeated dhikr moves on without momentum', (
      tester,
    ) async {
      final harness = await open(
        tester,
        evening,
        at: beforeOnce,
        before: (h) {
          for (var i = 0; i < 100; i++) {
            h.progress.count(evening.id, evening.items[beforeOnce]);
          }
        },
      );
      expect(find.text('لمسة للانتقال'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        await tester.tap(zone);
        await tester.pump(ms * 200);
        await tester.pump(ms * 150);
      }
      await rest(tester);
      expect(countOf(harness, evening, beforeOnce + 1), 0);
      expect(
        find.text(_position(beforeOnce + 2, evening.items.length)),
        findsOneWidget,
      );
      await tapZone(tester);
      expect(countOf(harness, evening, beforeOnce + 1), 1);
      await rest(tester);
    });

    testWidgets('with automatic move off it waits for a tap', (tester) async {
      final harness = await open(
        tester,
        evening,
        at: threes,
        before: (h) => h.prefs.setAutoAdvance(false),
      );
      await tapZone(tester, 3);
      expect(find.text('لمسة للانتقال'), findsNothing);
      await rest(tester);
      final here = _position(threes + 1, evening.items.length);
      expect(find.text(here), findsOneWidget);
      expect(find.text('لمسة للانتقال'), findsOneWidget);
      await tapZone(tester);
      await rest(tester);
      expect(find.text(here), findsNothing);
      expect(countOf(harness, evening, threes + 1), 0);
    });

    testWidgets('no move by itself with a screen reader', (tester) async {
      await open(
        tester,
        evening,
        at: threes,
        media: (data) => data.copyWith(accessibleNavigation: true),
      );
      await tapZone(tester, 3);
      await rest(tester);
      expect(
        find.text(_position(threes + 1, evening.items.length)),
        findsOneWidget,
      );
    });

    testWidgets('the zone keeps one height for every count', (tester) async {
      final heights = <double>{};
      for (final index in [0, threes, beforeOnce]) {
        await open(tester, evening, at: index);
        heights.add(tester.getSize(zone).height);
      }
      expect(heights, hasLength(1));
    });
  });

  group('moving', () {
    testWidgets('a swipe during the wait moves one page only', (tester) async {
      await open(tester, evening, at: threes);
      await tapZone(tester, 3);
      await tester.pump(ms * 100);
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1200);
      await rest(tester);
      expect(
        find.text(_position(threes + 2, evening.items.length)),
        findsOneWidget,
      );
    });

    testWidgets('a sheet cancels the move, the list goes where tapped', (
      tester,
    ) async {
      await open(tester, evening, at: threes);
      await tapZone(tester, 3);
      await tester.tap(find.bySemanticsLabel('قائمة الأذكار'));
      await rest(tester);
      expect(
        find.text(_position(threes + 1, evening.items.length)),
        findsOneWidget,
      );
      final row = find.byType(DhikrRow).at(threes);
      expect(tester.widget<DhikrRow>(row).selected, isTrue);
      expect(tester.widget<DhikrRow>(row).trailing, isNotNull);
      await tester.tap(find.byType(DhikrRow).at(threes + 2));
      await rest(tester);
      expect(
        find.text(_position(threes + 3, evening.items.length)),
        findsOneWidget,
      );
    });

    testWidgets('opening the list late in the wait still cancels the move', (
      tester,
    ) async {
      final start = firstWhere(
        afterPrayer,
        (i) => afterPrayer.items[i].count == 33,
      );
      await open(tester, afterPrayer, at: start);
      await tapZone(tester, 33);
      await tester.pump(ms * 290);
      await tester.tap(find.bySemanticsLabel('قائمة الأذكار'));
      await rest(tester);
      expect(
        find.text(_position(start + 1, afterPrayer.items.length)),
        findsOneWidget,
      );
    });

    testWidgets('dragging back during the page turn is respected', (
      tester,
    ) async {
      await open(tester, evening, at: threes);
      await tapZone(tester, 3);
      await tester.pump(ms * 200);
      final finger = await tester.startGesture(
        tester.getTopLeft(find.byType(PageView)) + const Offset(180, 60),
      );
      final pager = tester.widget<PageView>(find.byType(PageView)).controller!;
      while (pager.page == threes) {
        await tester.pump(ms * 16);
      }
      await tester.pump(ms * 32);
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(const Offset(-25, 0));
        await tester.pump(ms * 16);
      }
      await finger.up();
      await frames(tester);
      expect(
        find.text(_position(threes + 1, evening.items.length)),
        findsOneWidget,
      );
    });

    testWidgets('turning the phone during the page turn keeps the target', (
      tester,
    ) async {
      final start = firstWhere(
        evening,
        (i) => i > 3 && evening.items[i].count == 3,
      );
      await open(tester, evening, at: start);
      await tapZone(tester, 3);
      while (tester.widget<PageView>(find.byType(PageView)).controller!.page ==
          start) {
        await tester.pump(ms * 16);
      }
      await tester.pump(ms * 48);
      tester.view.physicalSize = const Size(740, 360);
      await frames(tester);
      expect(
        find.text(_position(start + 2, evening.items.length)),
        findsOneWidget,
      );
    });

    testWidgets('the background cancels the move', (tester) async {
      await open(tester, evening, at: threes);
      await tapZone(tester, 3);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await rest(tester);
      expect(
        find.text(_position(threes + 1, evening.items.length)),
        findsOneWidget,
      );
      expect(find.text('لمسة للانتقال'), findsOneWidget);
    });

    testWidgets('text size keeps the page and the count', (tester) async {
      final harness = await open(tester, evening, at: threes);
      await tapZone(tester, 2);
      final before = tester.getSize(_words(evening, threes)).height;
      harness.prefs.setTextStep(4);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(_words(evening, threes)).height,
        greaterThan(before),
      );
      expect(find.text('٢ من ٣'), findsOneWidget);
    });

    testWidgets('progress dropped under an open session goes to the first', (
      tester,
    ) async {
      final harness = await open(tester, evening, at: threes);
      await tapZone(tester, 2);
      harness.now = harness.now.add(const Duration(hours: 13));
      await tapZone(tester);
      await rest(tester);
      expect(find.text(_position(1, evening.items.length)), findsOneWidget);
      expect(countOf(harness, evening, 0), 0);
    });
  });

  group('undo', () {
    TextButton button(WidgetTester tester) => tester.widget(
      find.ancestor(
        of: find.text('تراجع'),
        matching: find.byWidgetPredicate((w) => w is TextButton),
      ),
    );

    testWidgets('takes one off and is off at zero', (tester) async {
      final harness = await open(tester, evening, at: threes);
      expect(button(tester).onPressed, isNull);
      await tapZone(tester, 2);
      await tester.tap(find.text('تراجع'));
      await tester.pumpAndSettle();
      expect(countOf(harness, evening, threes), 1);
    });

    testWidgets('after the last repetition it cancels the move', (
      tester,
    ) async {
      final harness = await open(tester, evening, at: threes);
      await tapZone(tester, 3);
      await tester.tap(find.text('تراجع'));
      await rest(tester);
      expect(countOf(harness, evening, threes), 2);
      expect(
        find.text(_position(threes + 1, evening.items.length)),
        findsOneWidget,
      );
    });

    testWidgets('after an automatic move it returns and takes one', (
      tester,
    ) async {
      final harness = await open(tester, evening, at: threes);
      await tapZone(tester, 3);
      await rest(tester);
      expect(
        find.text(_position(threes + 2, evening.items.length)),
        findsOneWidget,
      );
      await tester.tap(find.text('تراجع'));
      await rest(tester);
      expect(
        find.text(_position(threes + 1, evening.items.length)),
        findsOneWidget,
      );
      expect(countOf(harness, evening, threes), 2);
      await tester.tap(find.text('تراجع'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تراجع'));
      await tester.pumpAndSettle();
      expect(countOf(harness, evening, threes), 0);
      expect(button(tester).onPressed, isNull);
    });
  });

  group('the end', () {
    Future<void> toEnd(WidgetTester tester) async {
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1200);
      await tester.pumpAndSettle();
    }

    testWidgets('reading along without counting finishes the set', (
      tester,
    ) async {
      final harness = await open(
        tester,
        evening,
        at: evening.items.length - 1,
        fromHub: false,
      );
      await toEnd(tester);
      expect(find.text('تمّ بحمد الله'), findsOneWidget);
      expect(zone, findsNothing);
      expect(harness.progress.statusOf(evening), const SetFinished());
      final back = find.text('العودة إلى الأذكار');
      await tester.tap(back, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(harness.pushed, isEmpty);
      await tester.pump(ms * 700);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(harness.pushed.single.path, AppRouter.adhkarPath);
    });

    void allBut(int gap, AdhkarHarness h) {
      for (final (index, dhikr) in evening.items.indexed) {
        if (index == gap) continue;
        for (var i = 0; i < dhikr.count; i++) {
          h.progress.count(evening.id, dhikr);
        }
      }
      h.progress.moveTo(evening.id, evening.items[gap]);
    }

    testWidgets('filling the last gap finishes the set and shows the end', (
      tester,
    ) async {
      final harness = await open(
        tester,
        evening,
        at: threes,
        before: (h) => allBut(threes, h),
      );
      await tapZone(tester, 3);
      expect(harness.progress.statusOf(evening), const SetFinished());
      await rest(tester);
      expect(find.text('تمّ بحمد الله'), findsOneWidget);
    });

    testWidgets('without automatic move the next tap goes to the end, and a '
        'reader who swipes back still turns page by page', (tester) async {
      await open(
        tester,
        evening,
        at: threes,
        before: (h) {
          allBut(threes, h);
          h.prefs.setAutoAdvance(false);
        },
      );
      await tapZone(tester, 3);
      await rest(tester);
      expect(find.text('لمسة للانتقال'), findsOneWidget);
      await tapZone(tester);
      await rest(tester);
      expect(find.text('تمّ بحمد الله'), findsOneWidget);

      final length = evening.items.length;
      for (var i = 0; i < 2; i++) {
        await tester.fling(find.byType(PageView), const Offset(-300, 0), 1200);
        await rest(tester);
      }
      expect(find.text(_position(length - 1, length)), findsOneWidget);
      await tapZone(tester);
      await rest(tester);
      expect(find.text(_position(length, length)), findsOneWidget);
    });

    testWidgets('from the hub it goes back to the hub', (tester) async {
      await open(tester, evening, before: (h) => h.progress.finish(evening.id));
      expect(find.text('تمّ بحمد الله'), findsOneWidget);
      final back = find.text('العودة إلى الأذكار');
      await tester.tap(back, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('under'), findsNothing);
      await tester.pump(ms * 700);
      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.text('under'), findsOneWidget);
    });

    testWidgets('with counts left it leads to the first of them', (
      tester,
    ) async {
      final harness = await open(
        tester,
        evening,
        at: evening.items.length - 1,
        before: (h) => h.progress.count(evening.id, evening.items.last),
      );
      expect(evening.items.last.count, greaterThan(0));
      await toEnd(tester);
      expect(find.text('وصلت إلى آخر الأذكار'), findsOneWidget);
      expect(harness.progress.state[evening.id]!.finishedAt, isNull);
      await tester.pump(ms * 700);
      await tester.tap(find.text('متابعة ما بقي'));
      await tester.pumpAndSettle();
      expect(find.text(_position(1, evening.items.length)), findsOneWidget);
    });

    testWidgets('it offers the current set when that one is not done', (
      tester,
    ) async {
      final harness = await open(
        tester,
        afterPrayer,
        moment: AdhkarMoment.at(
          DateTime(2026, 12, 24, 15, 10),
          cairoTimes.timings,
        ),
        before: (h) => h.progress.finish(afterPrayer.id),
      );
      await tester.pump(ms * 700);
      await tester.tap(find.text('أذكار المساء'));
      await tester.pumpAndSettle();
      expect(harness.pushed.single.path, AppRouter.adhkarSessionPath);
      expect(
        (harness.pushed.single.extra! as AdhkarSessionArgs).id,
        AdhkarCategoryId.evening,
      );
    });

    testWidgets('tasbih always opens on its first dhikr', (tester) async {
      await open(tester, tasbih, before: (h) => h.progress.finish(tasbih.id));
      expect(find.text(_position(1, tasbih.items.length)), findsOneWidget);
    });
  });

  group('restart', () {
    Future<void> choose(WidgetTester tester) async {
      await tester.tap(find.bySemanticsLabel('خيارات القراءة'));
      await tester.pump(ms * 200);
      await tester.pumpAndSettle();
      await tester.tap(find.text('البدء من جديد'));
      await tester.pump(ms * 200);
      await tester.pumpAndSettle();
    }

    testWidgets('asks when something is counted', (tester) async {
      final harness = await open(tester, evening, at: threes);
      await tapZone(tester);
      await choose(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(countOf(harness, evening, threes), 1);
      await choose(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'البدء من جديد'),
        ),
      );
      await rest(tester);
      expect(countOf(harness, evening, threes), 0);
      expect(find.text(_position(1, evening.items.length)), findsOneWidget);
    });

    testWidgets('does not ask when nothing is counted', (tester) async {
      await open(tester, evening, at: threes);
      await choose(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text(_position(1, evening.items.length)), findsOneWidget);
    });
  });

  group('screen reader', () {
    testWidgets('the zone says its count and can be increased', (tester) async {
      final handle = tester.ensureSemantics();
      final harness = await open(tester, evening, at: threes);
      SemanticsNode node() => tester.getSemantics(zone);
      expect(node().label, evening.items[threes].title.ar);
      expect(node().value, '٠ من ٣');
      expect(node().increasedValue, '١ من ٣');
      tester.semantics.performAction(
        find.semantics.byLabel(evening.items[threes].title.ar).last,
        SemanticsAction.increase,
      );
      await tester.pumpAndSettle();
      expect(countOf(harness, evening, threes), 1);
      expect(node().value, '١ من ٣');
      handle.dispose();
    });

    testWidgets('reading order is source, favourite, undo, zone', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester, evening, at: threes);
      final labels = [
        for (final node in tester.semantics.simulatedAccessibilityTraversal())
          if (node.label.isNotEmpty || node.tooltip.isNotEmpty)
            node.label.isEmpty ? node.tooltip : node.label,
      ];
      final zoneLabel = evening.items[threes].title.ar;
      final order = [
        labels.indexWhere((label) => label.startsWith('المصدر')),
        labels.indexOf('حفظ'),
        labels.indexOf('تراجع'),
        labels.lastIndexOf(zoneLabel),
      ];
      expect(order, everyElement(greaterThan(0)));
      expect(order, [...order]..sort());
      handle.dispose();
    });

    testWidgets('focus follows a swipe, a choice from the list and the end', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final focused = <int>[];
      tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        (message) async {
          final event = message! as Map;
          if (event['type'] == 'focus') focused.add(event['nodeId'] as int);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler(SystemChannels.accessibility, null),
      );
      await open(
        tester,
        evening,
        at: threes,
        media: (data) => data.copyWith(accessibleNavigation: true),
      );
      Future<void> expectFocusOn(Finder text) async {
        await frames(tester);
        expect(focused, isNotEmpty);
        expect(focused.last, tester.getSemantics(text).id);
        focused.clear();
      }

      await tester.fling(find.byType(PageView), const Offset(300, 0), 1200);
      await expectFocusOn(_words(evening, threes + 1));
      await tester.tap(find.bySemanticsLabel('قائمة الأذكار'));
      await frames(tester);
      await tester.tap(find.byType(DhikrRow).at(threes - 1));
      await expectFocusOn(_words(evening, threes - 1));
      final pager = tester.widget<PageView>(find.byType(PageView)).controller!;
      pager.jumpToPage(evening.items.length - 1);
      await expectFocusOn(_words(evening, evening.items.length - 1));
      await tester.fling(find.byType(PageView), const Offset(300, 0), 1200);
      await expectFocusOn(find.text('تمّ بحمد الله'));
      handle.dispose();
    });

    testWidgets('a completion counted again after undo is spoken again', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(
        tester,
        evening,
        at: threes,
        media: (data) => data.copyWith(accessibleNavigation: true),
      );
      final live = find.semantics.byFlag(SemanticsFlag.isLiveRegion);
      await tapZone(tester, 3);
      expect(live.evaluate().single.label, 'تمّ');
      await tester.tap(find.text('تراجع'));
      await rest(tester);
      expect(live.evaluate().single.label, isEmpty);
      await tapZone(tester);
      expect(live.evaluate().single.label, 'تمّ');
      handle.dispose();
    });

    testWidgets('only the last repetition and a move are spoken', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await open(tester, evening, at: threes);
      String spoken() => tester
          .widgetList<Semantics>(find.byType(Semantics))
          .singleWhere((w) => w.container && (w.properties.liveRegion ?? false))
          .properties
          .label!;
      expect(spoken(), '');
      await tapZone(tester, 2);
      expect(spoken(), '');
      await tapZone(tester);
      expect(spoken(), 'تمّ');
      await rest(tester);
      expect(
        spoken(),
        '${_position(threes + 2, evening.items.length)}، '
        '${evening.items[threes + 1].title.ar}',
      );
      handle.dispose();
    });
  });

  testWidgets('the screen is held awake, and let go when idle or left', (
    tester,
  ) async {
    final wake = RecordingWake();
    final harness = await open(tester, evening, wake: wake);
    expect(wake.calls.last, isTrue);
    await tester.pump(const Duration(minutes: 5));
    expect(wake.calls.last, isFalse);
    await tapZone(tester);
    expect(wake.calls.last, isTrue);
    await rest(tester);
    harness.router.go('/under');
    await tester.pumpAndSettle();
    expect(wake.calls.last, isFalse);
  });

  group('layout', () {
    testWidgets('landscape puts the zone beside the leaf', (tester) async {
      await open(tester, evening, at: threes, size: const Size(740, 360));
      expect(tester.takeException(), isNull);
      final leaf = tester.getRect(find.byType(DhikrLeaf).first);
      final hand = tester.getRect(zone);
      expect(hand.right, lessThanOrEqualTo(leaf.left + 1));
      expect(hand.width, closeTo(296, 1));
    });

    testWidgets('the longest text of every set fits', (tester) async {
      for (final id in AdhkarCategoryId.values.where((id) => id.isSet)) {
        final category = adhkarCategory(id);
        final longest = category.items.indexed.reduce(
          (a, b) => a.$2.words.length >= b.$2.words.length ? a : b,
        );
        for (final locale in ['ar', 'en']) {
          await open(
            tester,
            category,
            at: longest.$1,
            size: const Size(320, 560),
            textScale: 1.3,
            locale: locale,
          );
          expect(tester.takeException(), isNull, reason: '$id $locale');
        }
      }
    });

    testWidgets('evening fits small screens and large text', (tester) async {
      for (final (size, scale, locale) in [
        (const Size(320, 560), 2.0, 'ar'),
        (const Size(320, 560), 1.3, 'en'),
        (const Size(568, 320), 1.3, 'ar'),
        (const Size(800, 1200), 1.0, 'en'),
      ]) {
        for (final index in [0, threes, beforeOnce]) {
          await open(
            tester,
            evening,
            at: index,
            size: size,
            textScale: scale,
            locale: locale,
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '$size $scale $locale $index',
          );
        }
      }
    });
  });
}

String _digits(int value) => [
  for (final digit in '$value'.split('')) '٠١٢٣٤٥٦٧٨٩'[int.parse(digit)],
].join();

String _position(int position, int total) =>
    '${_digits(position)} من ${_digits(total)}';

Finder _words(AdhkarCategory category, int index) => find
    .descendant(
      of: find.byKey(GlobalObjectKey(category.items[index])),
      matching: find.byType(DhikrText),
    )
    .first;
