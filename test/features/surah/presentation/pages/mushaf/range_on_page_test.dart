import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/now_playing_route.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player_sheet.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/mushaf_page_ink.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/reader_slot.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

import '../../../../../support/app_harness.dart';
import '../../../mushaf_bounds_fixture.dart';
import 'mushaf_page_harness.dart';

AyahIdentifier id(int s, int a) => AyahIdentifier(surah: s, ayah: a);
Finder key(String name) => find.byKey(ValueKey(name));

Offset on(WidgetTester tester, int page, AyahIdentifier ayah) {
  final art = tester.getRect(
    find.byWidgetPredicate((w) => w is MushafPageInk && w.page == page),
  );
  final line = boundsOf(page).firstWhere((b) => b.ayah == ayah).lines.first;
  return Offset(
    art.left + (line.x + line.w / 2) * art.width,
    art.top + (line.y + line.h / 2) * art.height,
  );
}

Future<MushafHarness> pick(
  WidgetTester tester, {
  int page = 294,
  AyahIdentifier? playing,
  double textScale = 1,
  String locale = 'ar',
  bool loading = false,
}) async {
  final h = await pumpMushafPage(
    tester,
    MushafArgs(page: page),
    textScale: textScale,
    locale: locale,
  );
  final at = playing ?? id(18, 10);
  h.playback.push(
    PlaybackState(
      currentAyah: loading ? null : at,
      requestedAyah: at,
      rangeStart: id(at.surah, at.ayah),
      rangeEnd: id(at.surah, at.ayah + 3),
      isPlaying: !loading,
      isLoading: loading,
      isWaiting: loading,
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(key('slot-player'));
  await tester.pumpAndSettle();
  final repeat = find.text(locale == 'ar' ? 'التكرار' : 'Repeat').hitTestable();
  await tester.ensureVisible(
    find.text(locale == 'ar' ? 'التكرار' : 'Repeat').first,
  );
  await tester.pumpAndSettle();
  await tester.tap(repeat.first);
  await tester.pumpAndSettle();
  final choose = find.text(
    locale == 'ar' ? 'التحديد على الصفحة' : 'Choose on the page',
  );
  await tester.ensureVisible(choose);
  await tester.pumpAndSettle();
  await tester.tap(choose);
  await tester.pumpAndSettle();
  return h;
}

void main() {
  setUpAll(loadAppFonts);
  setUp(setUpMushafHarness);

  testWidgets('a tap moves the nearest end and apply sends the passage', (
    tester,
  ) async {
    final h = await pick(tester);
    expect(find.byType(PlayerSheet), findsNothing);
    expect(find.text('من الآية ١٠ إلى الآية ١٣'), findsOneWidget);
    expect(find.text('لمس آية ينقل أقرب طرف'), findsOneWidget);
    await tester.tapAt(on(tester, 294, id(18, 15)));
    await tester.pumpAndSettle();
    expect(find.text('من الآية ١٠ إلى الآية ١٥'), findsOneWidget);
    await tester.tapAt(on(tester, 294, id(18, 11)));
    await tester.pumpAndSettle();
    expect(find.text('من الآية ١١ إلى الآية ١٥'), findsOneWidget);
    await tester.tap(key('pick-apply'));
    await tester.pumpAndSettle();
    expect(h.playback.applied.single.start, id(18, 11));
    expect(h.playback.applied.single.end, id(18, 15));
    expect(key('pick-apply'), findsNothing);
    expect(key('slot-player'), findsOneWidget);
    await closeReader(tester);
  });

  for (final knob in [false, true]) {
    testWidgets(
      'a grip dragged by its ${knob ? 'knob' : 'bar'} moves its end',
      (tester) async {
        final h = await pick(tester);
        final grip = tester.getRect(key('grip-end'));
        final by = knob ? Offset(0, grip.height / 2 - 4) : Offset.zero;
        final drag = await tester.startGesture(grip.center + by);
        await drag.moveBy(const Offset(4, 24));
        await drag.moveTo(on(tester, 294, id(18, 14)) + by);
        await tester.pump();
        expect(find.text('من الآية ١٠ إلى الآية ١٤'), findsOneWidget);
        await drag.moveTo(on(tester, 294, id(18, 12)) + by);
        await drag.up();
        await tester.pumpAndSettle();
        expect(find.text('من الآية ١٠ إلى الآية ١٢'), findsOneWidget);
        expect(h.mushaf.state.currentPage, 294);
        await closeReader(tester);
      },
    );
  }

  testWidgets('a marker put meanwhile is said until the choice goes on', (
    tester,
  ) async {
    await pick(tester);
    await tester.tap(key('head-marker'));
    await tester.pumpAndSettle();
    await tester.tap(key('marker-put-wird'));
    await tester.pumpAndSettle();
    expect(find.text('تراجع'), findsOneWidget);
    expect(key('pick-apply'), findsNothing);
    await tester.tapAt(on(tester, 294, id(18, 15)));
    await tester.pumpAndSettle();
    expect(find.text('من الآية ١٠ إلى الآية ١٥'), findsOneWidget);
    expect(key('pick-apply'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('a failure meanwhile is said, and the passage stays', (
    tester,
  ) async {
    final h = await pick(tester);
    h.playback.fail();
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تشغيل الآية ١٠'), findsOneWidget);
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(h.playback.retryCalls, 1);
    expect(key('pick-apply'), findsOneWidget);
    expect(find.text('من الآية ١٠ إلى الآية ١٣'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('another surah stops at the end of this one and says why', (
    tester,
  ) async {
    await pick(tester, page: 293, playing: id(17, 106));
    await tester.tapAt(on(tester, 293, id(18, 2)));
    await tester.pumpAndSettle();
    expect(find.text('المقطع داخل سورة واحدة'), findsOneWidget);
    expect(find.text('من الآية ١٠٦ إلى الآية ١١١'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('cancel and back leave everything as it was', (tester) async {
    final h = await pick(tester);
    await tester.tapAt(on(tester, 294, id(18, 15)));
    await tester.pumpAndSettle();
    await tester.tap(key('pick-cancel'));
    await tester.pumpAndSettle();
    expect(h.playback.applied, isEmpty);
    expect(key('grip-start'), findsNothing);
    expect(h.mushaf.state.followPlayback, isTrue);
    await closeReader(tester);
  });

  testWidgets('the system back closes the choice, not the reader', (
    tester,
  ) async {
    await pick(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(key('pick-apply'), findsNothing);
    expect(find.byType(PageView), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('the passage stays while pages turn and the voice moves on', (
    tester,
  ) async {
    final h = await pick(tester);
    h.playback.push(
      h.playback.state.copyWith(
        currentAyah: id(18, 16),
        requestedAyah: id(18, 16),
      ),
    );
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 294);
    await tester.fling(find.byType(PageView), const Offset(300, 0), 2000);
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 295);
    await tester.tapAt(on(tester, 295, id(18, 18)));
    await tester.pumpAndSettle();
    expect(find.text('من الآية ١٠ إلى الآية ١٨'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('a voice that reaches the page shown does not turn it', (
    tester,
  ) async {
    final h = await pick(tester);
    await tester.fling(find.byType(PageView), const Offset(300, 0), 2000);
    await tester.pumpAndSettle();
    for (final ayah in [id(18, 16), boundsOf(296).first.ayah]) {
      h.playback.push(
        h.playback.state.copyWith(currentAyah: ayah, requestedAyah: ayah),
      );
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 295);
    }
    h.playback.push(
      h.playback.state.copyWith(
        currentAyah: id(18, 17),
        requestedAyah: id(18, 17),
      ),
    );
    await tester.tap(key('pick-cancel'));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.followPlayback, isTrue);
    await closeReader(tester);
  });

  testWidgets('a choice made while the voice loads is not turned away', (
    tester,
  ) async {
    final h = await pick(tester, loading: true);
    h.playback.sound();
    await tester.pumpAndSettle();
    h.playback.recite(id(18, 16));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 294);
    expect(key('pick-apply'), findsOneWidget);
    await tester.tap(key('pick-cancel'));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 295);
    await closeReader(tester);
  });

  testWidgets('a passage applied after the voice went on starts on this page', (
    tester,
  ) async {
    final h = await pick(tester, playing: id(18, 15));
    h.playback.recite(id(18, 16));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 294);
    await tester.tapAt(on(tester, 294, id(18, 12)));
    await tester.pumpAndSettle();
    h.playback.slow = true;
    final pages = <int>[];
    final sub = h.mushaf.stream.listen((s) => pages.add(s.currentPage));
    addTearDown(sub.cancel);
    await tester.tap(key('pick-apply'));
    await tester.pumpAndSettle();
    expect(h.playback.playRanges.single.$1, id(18, 12));
    h.playback.sound();
    await tester.pumpAndSettle();
    expect(pages, isNotEmpty);
    expect(pages, everyElement(294));
    expect(key('slot-player'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('the recitation notification ends the choice', (tester) async {
    final h = await pick(tester);
    h.playback.recite(id(18, 16));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 294);
    nowPlayingResume.add(null);
    await tester.pumpAndSettle();
    expect(key('pick-apply'), findsNothing);
    expect(h.mushaf.state.currentPage, 295);
    expect(key('slot-player'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('a reader opened for a passage is choosing it at once', (
    tester,
  ) async {
    final h = await pumpMushafPage(
      tester,
      MushafArgs.picking(RangeDraft(start: id(18, 10), end: id(18, 13))),
      playback: FakePlayback(
        PlaybackState(
          currentAyah: id(18, 17),
          requestedAyah: id(18, 17),
          rangeStart: id(18, 10),
          rangeEnd: id(18, 20),
          isPlaying: true,
        ),
      ),
    );
    expect(h.mushaf.state.currentPage, 294);
    expect(find.text('من الآية ١٠ إلى الآية ١٣'), findsOneWidget);
    await tester.tapAt(on(tester, 294, id(18, 15)));
    await tester.pumpAndSettle();
    await tester.tap(key('pick-cancel'));
    await tester.pumpAndSettle();
    expect(h.playback.applied, isEmpty);
    expect(h.mushaf.state.currentPage, 294);
    expect(key('slot-follow'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('every ayah says its number and its place in the passage', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pick(tester);
    for (final label in [
      'الآية ١٠، بداية المقطع',
      'الآية ١١، داخل المقطع',
      'الآية ١٣، نهاية المقطع',
      'الآية ١٤',
    ]) {
      expect(find.semantics.byLabel(label), findsOne, reason: label);
    }
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
    await closeReader(tester);
  });

  for (final locale in ['ar', 'en']) {
    for (final scale in [1.0, 1.15, 1.3, 2.0]) {
      testWidgets('the slot fits in $locale at $scale', (tester) async {
        await pick(tester, locale: locale, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(key('pick-apply').hitTestable(), findsOneWidget);
        final texts = find.descendant(
          of: find.byType(ReaderSlot),
          matching: find.byType(RichText),
        );
        for (final text in tester.renderObjectList<RenderParagraph>(texts)) {
          expect(
            text.didExceedMaxLines,
            isFalse,
            reason: text.text.toPlainText(),
          );
        }
        await closeReader(tester);
      });
    }
  }
}
