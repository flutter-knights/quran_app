import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/router/now_playing_route.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/core/constants/leaf_tap_action.dart';
import 'package:quran_app/core/constants/mushaf_reading_mode.dart';
import 'package:quran_app/core/helper%20functions/basmala_helpers.dart';
import 'package:quran_app/core/utils/uthmani_text.dart';
import 'package:quran_app/features/ayah_share/presentation/cubit/ayah_share_cubit.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/ayah_share_sheet.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/marker_sheet.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/playback_failure.dart';
import 'package:quran_app/features/quran_playback/domain/services/quran_page_service.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player_sheet.dart';
import 'package:quran_app/features/surah/domain/entities/last_read.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/display_sheet.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/mushaf_page_ink.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_frame.dart';
import 'package:quran_app/features/surah/presentation/widgets/anchored_list.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/reader_head.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/reader_slot.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';
import 'package:quran_app/features/surah/presentation/utils/page_crop.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';
import 'package:quran_app/features/tafsir/presentation/cubit/tafsir_cubit.dart';

import '../../../../../support/fonts.dart';
import '../../../../ayah_share/ayah_share_fakes.dart';
import '../../../../bookmarks/place_fakes.dart';
import '../../../../tafsir/tafsir_fakes.dart';
import '../../../mushaf_bounds_fixture.dart';
import 'mushaf_page_harness.dart';

AyahIdentifier id(int s, int a) => AyahIdentifier(surah: s, ayah: a);
AyahIdentifier firstOf(int page) => boundsOf(page).first.ayah;
Finder key(String name) => find.byKey(ValueKey(name));

const kahf = MushafArgs(page: 294);
const middle = Offset(180, 380);

Rect artOf(WidgetTester tester, int page) => tester.getRect(
  find.byWidgetPredicate((w) => w is MushafPageInk && w.page == page),
);

Rect ayahRect(WidgetTester tester, int page, AyahIdentifier ayah) {
  final art = artOf(tester, page);
  final lines = boundsOf(page).firstWhere((b) => b.ayah == ayah).lines;
  return [
    for (final l in lines)
      Rect.fromLTWH(
        art.left + l.x * art.width,
        art.top + l.y * art.height,
        l.w * art.width,
        l.h * art.height,
      ),
  ].reduce((a, b) => a.expandToInclude(b));
}

double slotTop(WidgetTester tester) =>
    tester.getTopLeft(find.byType(ReaderSlot)).dy;

Future<void> hold(WidgetTester tester, int page, AyahIdentifier ayah) async {
  final art = artOf(tester, page);
  final line = boundsOf(page).firstWhere((b) => b.ayah == ayah).lines.first;
  await tester.longPressAt(
    Offset(
      art.left + (line.x + line.w / 2) * art.width,
      art.top + (line.y + line.h / 2) * art.height,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> turn(WidgetTester tester, {bool forward = true}) async {
  await tester.fling(
    find.byType(PageView),
    Offset(forward ? 300 : -300, 0),
    2000,
  );
  await tester.pumpAndSettle();
}

Future<void> jumpTo(WidgetTester tester, String page) async {
  await tap(tester, key('head-title'));
  await tester.enterText(find.byType(TextField), page);
  await tester.pump();
  await tap(tester, key('index-go'));
}

Future<void> back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void whole(WidgetTester tester, Finder of, String reason) {
  final texts = find.descendant(of: of, matching: find.byType(RichText));
  for (final text in tester.renderObjectList<RenderParagraph>(texts)) {
    final said = '$reason: ${text.text.toPlainText()}';
    expect(text.didExceedMaxLines, isFalse, reason: said);
    expect(
      text.size.width,
      greaterThanOrEqualTo(text.getMinIntrinsicWidth(double.infinity) - .01),
      reason: said,
    );
  }
}

void main() {
  setUpAll(loadAppFonts);
  setUp(setUpMushafHarness);

  group('the page', () {
    testWidgets('never moves and is never covered by a slot role', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      final art = artOf(tester, 294);
      expect(
        (art.width * PageCrop.window.width / mushafPageSize.width) /
            (art.height * PageCrop.window.height / mushafPageSize.height),
        closeTo(PageCrop.window.aspect, 1e-6),
      );
      final last = ayahRect(tester, 294, id(18, 15)).bottom;
      void still(String role) {
        expect(artOf(tester, 294), art, reason: role);
        expect(slotTop(tester), greaterThanOrEqualTo(last - 2), reason: role);
      }

      expect(key('slot-listen'), findsOneWidget);
      still('controls');
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(find.text('صفحة ٢٩٤'), findsOneWidget);
      still('rest');
      h.mushaf.select(id(18, 15));
      await tester.pumpAndSettle();
      still('ayah');
      await tap(tester, key('slot-save'));
      expect(key('slot-action'), findsOneWidget);
      still('message');
      h.mushaf.clearSelection();
      h.playback.recite(id(18, 9));
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(key('slot-toggle'), findsOneWidget);
      still('recitation');
      await closeReader(tester);
    });

    testWidgets('the tafsir slides it by whole lines and shows the ayah', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      final before = artOf(tester, 294);
      final pitch =
          ayahRect(tester, 294, id(18, 15)).top -
          ayahRect(tester, 294, id(18, 14)).top;
      for (final ayah in [id(18, 5), id(18, 10), id(18, 12), id(18, 15)]) {
        h.mushaf.select(ayah);
        await tester.pumpAndSettle();
        await tap(tester, key('slot-tafsir'));
        final up = before.top - artOf(tester, 294).top;
        final panel = tester.getRect(key('tafsir-text'));
        final lines = ayahRect(tester, 294, ayah);
        expect(up / (pitch / 2), closeTo((up / (pitch / 2)).round(), .05));
        expect(lines.bottom, lessThan(panel.top), reason: '$ayah');
        expect(
          lines.top,
          greaterThan(tester.getBottomLeft(key('head-search')).dy - 12),
          reason: '$ayah',
        );
        await tap(tester, key('tafsir-close'));
        expect(artOf(tester, 294), before);
      }
      await closeReader(tester);
    });

    for (final (ayah, moves) in [(id(18, 6), false), (id(18, 15), true)]) {
      testWidgets('the marker sheet leaves ayah ${ayah.ayah} in sight', (
        tester,
      ) async {
        final h = await pumpMushafPage(tester, kahf);
        h.mushaf.select(ayah);
        await tester.pumpAndSettle();
        final before = artOf(tester, 294);
        final pitch =
            ayahRect(tester, 294, id(18, 15)).top -
            ayahRect(tester, 294, id(18, 14)).top;
        await tap(tester, key('slot-marker'));
        final up = before.top - artOf(tester, 294).top;
        expect(up, moves ? greaterThan(0) : 0);
        expect(up / (pitch / 2), closeTo((up / (pitch / 2)).round(), .05));
        expect(
          ayahRect(tester, 294, ayah).bottom,
          lessThan(tester.getTopLeft(find.byType(MarkerSheet)).dy + 2),
        );
        await tap(tester, key('marker-put-wird'));
        expect(h.fawasil.state.slots[FasilSlot.wird]!.ayah, ayah);
        expect(artOf(tester, 294), before);
        await closeReader(tester);
      });
    }

    testWidgets('a marker for the page does not move it', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 15));
      await tester.pumpAndSettle();
      final before = artOf(tester, 294);
      await tap(tester, key('head-marker'));
      expect(artOf(tester, 294), before);
      await closeReader(tester);
    });

    testWidgets('a tap calls the controls and a tap or a swipe hides them', (
      tester,
    ) async {
      await pumpMushafPage(tester, kahf);
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(key('slot-listen'), findsNothing);
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(key('slot-listen'), findsOneWidget);
      await turn(tester);
      expect(key('slot-listen'), findsNothing);
      expect(find.text('صفحة ٢٩٥'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('a tap on the resting page number opens the index', (
      tester,
    ) async {
      await pumpMushafPage(tester, kahf);
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      await tap(tester, find.text('صفحة ٢٩٤'));
      expect(find.text('الفهرس'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('holds only itself and one neighbour on each side', (
      tester,
    ) async {
      await pumpMushafPage(tester, kahf);
      await loadArt(tester);
      Future<bool> held(int page) async {
        final status = await tester.runAsync(
          () => AssetImage(
            AssetsDir.mushafPage(page),
          ).obtainCacheStatus(configuration: ImageConfiguration.empty),
        );
        return status!.tracked;
      }

      expect([
        for (final p in [293, 294, 295]) await held(p),
      ], everyElement(isTrue));
      await turn(tester);
      await turn(tester);
      await loadArt(tester);
      expect(await held(293), isFalse);
      expect(await held(294), isFalse);
      expect([
        for (final p in [295, 296, 297]) await held(p),
      ], everyElement(isTrue));
      await closeReader(tester);
    });

    testWidgets('a page that cannot be read offers a retry and its '
        'neighbours', (tester) async {
      mushafBounds.failing.add(294);
      final h = await pumpMushafPage(
        tester,
        kahf,
        places: [fasilPlace(FasilSlot.wird, id(18, 10))],
      );
      expect(find.text('تعذّر فتح الصفحة ٢٩٤'), findsOneWidget);
      expect(find.textContaining('فاصل الورد في مكانه'), findsOneWidget);
      mushafBounds.failing.clear();
      await tap(tester, find.text('إعادة المحاولة'));
      expect(find.byType(MushafPageInk), findsWidgets);
      expect(h.mushaf.state.pageAyahs, isNotEmpty);

      mushafBounds.failing.add(295);
      await turn(tester);
      expect(find.text('تعذّر فتح الصفحة ٢٩٥'), findsOneWidget);
      await tap(tester, find.text('صفحة ٢٩٦'));
      expect(h.mushaf.state.currentPage, 296);
      await closeReader(tester);
    });
  });

  group('an ayah', () {
    testWidgets('every ayah of the page answers a long press on it', (
      tester,
    ) async {
      final h = await pumpMushafPage(
        tester,
        kahf,
        settings: FakeSettings(tapAction: LeafTapAction.options),
      );
      for (final bound in boundsOf(294)) {
        await hold(tester, 294, bound.ayah);
        expect(h.mushaf.state.selectedAyah, bound.ayah);
      }
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(h.mushaf.state.selectedAyah, isNull);
      await closeReader(tester);
    });

    testWidgets('a long press opens the meaning and settles the hint', (
      tester,
    ) async {
      final h = await pumpMushafPage(
        tester,
        kahf,
        settings: FakeSettings(hintSeen: false),
      );
      expect(find.textContaining('الضغط مطوّلًا'), findsOneWidget);
      await hold(tester, 294, id(18, 10));
      expect(h.tafsir.loads, [id(18, 10)]);
      expect(key('tafsir-text'), findsOneWidget);
      expect(h.settings.state.settingsModel.hintSeen, isTrue);
      expect(find.text('الكهف، الآية ١٠'), findsOneWidget);
      expect(key('head-close'), findsNothing);
      await closeReader(tester);
    });

    testWidgets('the controls follow the first hint, whatever was touched', (
      tester,
    ) async {
      for (final way in ['فهمت', 'hold']) {
        await pumpMushafPage(
          tester,
          kahf,
          settings: FakeSettings(
            hintSeen: false,
            tapAction: LeafTapAction.options,
          ),
        );
        await turn(tester);
        if (way == 'hold') {
          await hold(tester, 295, id(18, 17));
          await tap(tester, key('head-close'));
        } else {
          await tap(tester, find.text(way));
        }
        expect(find.text('أماكني'), findsOneWidget, reason: way);
        await closeReader(tester);
      }
    });

    testWidgets('with الخيارات a long press shows only the actions', (
      tester,
    ) async {
      final h = await pumpMushafPage(
        tester,
        kahf,
        settings: FakeSettings(tapAction: LeafTapAction.options),
      );
      await hold(tester, 294, id(18, 10));
      expect(h.tafsir.loads, isEmpty);
      expect(key('slot-tafsir'), findsOneWidget);
      await tap(tester, key('head-close'));
      expect(h.mushaf.state.selectedAyah, isNull);
      await closeReader(tester);
    });

    testWidgets('back closes the tafsir, then the ayah, then the reader', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      await hold(tester, 294, id(18, 10));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(key('tafsir-text'), findsNothing);
      expect(h.mushaf.state.selectedAyah, id(18, 10));
      await tap(tester, key('head-back'));
      expect(h.mushaf.state.selectedAyah, isNull);
      await tap(tester, key('head-back'));
      expect(find.text('at ${AppRouter.homePath}'), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
    });

    testWidgets('استماع plays from it to the end of its surah', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      await tap(tester, key('slot-listen'));
      expect(h.playback.playRanges, [(id(18, 10), id(18, 110))]);
      expect(h.mushaf.state.selectedAyah, isNull);
      expect(find.text('الآية ١٠ من ١١٠'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('حفظ saves it and تراجع takes it back', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      await tap(tester, key('slot-save'));
      expect(h.saved.state.contains(id(18, 10)), isTrue);
      expect(key('saved-18:10'), findsOneWidget);
      expect(find.text('حُفظت الآية ١٠ من سورة الكهف'), findsOneWidget);
      await tap(tester, key('slot-action'));
      expect(h.saved.state.contains(id(18, 10)), isFalse);
      await closeReader(tester);
    });

    testWidgets('a failed save says so and can be tried again', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      h.places.failNext = true;
      await tap(tester, key('slot-save'));
      expect(h.saved.state.contains(id(18, 10)), isFalse);
      await tap(tester, find.text('إعادة المحاولة'));
      expect(h.saved.state.contains(id(18, 10)), isTrue);
      await closeReader(tester);
    });

    testWidgets('a message leaves by itself after 8 seconds', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      await tap(tester, key('slot-save'));
      await tester.pump(const Duration(seconds: 7));
      expect(key('slot-action'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(key('slot-tafsir'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('المزيد copies the ayah', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      await tap(tester, key('slot-more'));
      expect(find.text('مشاركة'), findsOneWidget);
      final verse = await tester.runAsync(() => uthmaniText(18, 10));
      await tester.tap(key('slot-copy'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(h.copied.single, startsWith(verse!));
      expect(h.copied.single, contains('الكهف'));
      expect(find.text('نُسخت'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('نُسخت'), findsNothing);
      await tap(tester, key('slot-less'));
      expect(key('slot-tafsir'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('فاصل puts a marker here and تراجع takes it away', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      await tap(tester, key('slot-marker'));
      await tap(tester, key('marker-put-wird'));
      expect(h.fawasil.state.slots[FasilSlot.wird]!.ayah, id(18, 10));
      expect(key('flag-18:10'), findsOneWidget);
      await tap(tester, key('slot-action'));
      expect(h.fawasil.state.slots, isEmpty);
      expect(key('flag-18:10'), findsNothing);
      await closeReader(tester);
    });

    testWidgets('the arrows walk the tafsir from ayah to ayah across pages', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      await hold(tester, 294, id(18, 15));
      await tap(tester, key('tafsir-next'));
      expect(h.mushaf.state.currentPage, 295);
      expect(h.mushaf.state.selectedAyah, id(18, 16));
      expect(h.tafsir.loads.last, id(18, 16));
      await tap(tester, key('tafsir-previous'));
      expect(h.mushaf.state.currentPage, 294);
      await closeReader(tester);
    });

    testWidgets('a surah title offers the surah and the page', (tester) async {
      final h = await pumpMushafPage(tester, const MushafArgs(page: 293));
      await hold(tester, 293, id(18, 0));
      expect(find.text('سورة الكهف'), findsOneWidget);
      expect(find.text('١١٠ آيات، مكية'), findsOneWidget);
      expect(h.tafsir.loads, isEmpty);
      await tap(tester, key('slot-surah'));
      expect(h.playback.playRanges, [(id(18, 1), id(18, 110))]);
      await closeReader(tester);
    });

    testWidgets('a sajda ayah says so', (tester) async {
      final h = await pumpMushafPage(tester, const MushafArgs(page: 293));
      h.mushaf.select(id(17, 109));
      await tester.pumpAndSettle();
      expect(find.textContaining('سجدة'), findsOneWidget);
      await closeReader(tester);
    });
  });

  group('listening options', () {
    testWidgets('stand beside استماع while nothing plays', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      final options = find.byTooltip('خيارات الاستماع');
      final listen = tester.getRect(key('slot-listen'));
      expect(tester.getRect(options).right, closeTo(listen.left - 4, 1));
      await tap(tester, options);
      expect(find.byType(PlayerSheet), findsOneWidget);
      await tap(tester, find.text('بدء الاستماع'));
      expect(h.playback.playRanges, [(id(18, 5), id(18, 110))]);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(find.text('الفهرس'), findsOneWidget);
      expect(options, findsNothing);
      await closeReader(tester);
    });

    testWidgets('open on the page or ayah shown, not on the last read', (
      tester,
    ) async {
      final h = await pumpMushafPage(
        tester,
        const MushafArgs(page: 294, origin: MushafOrigin.jump),
        stored: LastRead(page: 42, ayah: id(2, 255)),
      );
      Future<(AyahIdentifier?, AyahIdentifier?)> opened() async {
        final sheet = tester.widget<PlayerSheet>(find.byType(PlayerSheet));
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        return (sheet.from, sheet.to);
      }

      await tap(tester, key('slot-options'));
      expect(await opened(), (id(18, 5), id(18, 110)));
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      await tester.longPress(key('slot-listen'));
      await tester.pumpAndSettle();
      expect(await opened(), (id(18, 10), id(18, 110)));
      await closeReader(tester);
    });
  });

  group('the recitation', () {
    testWidgets('names the reciter in the language of the app', (tester) async {
      final h = await pumpMushafPage(tester, kahf, locale: 'en');
      h.playback.recite(id(18, 10));
      await tester.pumpAndSettle();
      final reciter = h.playback.state.reciter;
      expect(reciter.nameIn('en'), isNot(reciter.arabicName));
      expect(find.text(reciter.nameIn('en')), findsOneWidget);
      expect(find.text(reciter.arabicName), findsNothing);
      await closeReader(tester);
    });

    testWidgets('waits for an ayah the reader was opened on', (tester) async {
      final h = await pumpMushafPage(
        tester,
        MushafArgs.focus(id(18, 12)),
        playback: FakePlayback(
          PlaybackState(
            currentAyah: id(18, 10),
            requestedAyah: id(18, 10),
            isPlaying: true,
          ),
        ),
      );
      h.playback.recite(id(18, 16));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 294);
      await tap(tester, key('head-close'));
      expect(h.mushaf.state.currentPage, 295);
      expect(h.mushaf.state.followPlayback, isTrue);
      await closeReader(tester);
    });

    testWidgets('turns the page and keeps the slot', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 15));
      await tester.pumpAndSettle();
      expect(key('now-dot'), findsOneWidget);
      h.playback.recite(id(18, 16));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 295);
      expect(h.mushaf.state.followPlayback, isTrue);
      expect(key('slot-return'), findsNothing);
      expect(find.text('الآية ١٦ من ١١٠'), findsOneWidget);
      await tap(tester, key('slot-toggle'));
      expect(h.playback.pauseCalls, 1);
      await tap(tester, key('slot-next'));
      expect(find.text('الآية ١٧ من ١١٠'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('a tap shows the controls and a second one the recitation', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(find.text('الفهرس'), findsOneWidget);
      expect(key('slot-toggle'), findsOneWidget);
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(find.text('الآية ٩ من ١١٠'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('on another page a tap shows the controls too', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      await turn(tester);
      for (var i = 0; i < 2; i++) {
        expect(key('slot-follow'), findsOneWidget);
        expect(find.text('أماكني'), findsNothing);
        await tester.tapAt(middle);
        await tester.pumpAndSettle();
        expect(key('slot-follow'), findsNothing);
        expect(find.text('أماكني'), findsOneWidget);
        await tester.tapAt(middle);
        await tester.pumpAndSettle();
      }
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      await tap(tester, find.text('الفهرس'));
      await tester.enterText(find.byType(TextField), '٥٠');
      await tester.pump();
      await tap(tester, key('index-go'));
      expect(find.text('العودة إلى صفحة ٢٩٥'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('a tap answers after a jump to its page', (tester) async {
      final h = await pumpMushafPage(tester, const MushafArgs(page: 293));
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await turn(tester, forward: false);
      await jumpTo(tester, '٢٩٤');
      expect(key('slot-player'), findsOneWidget);
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(find.text('أماكني'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('its dot is red and said only while it sounds', (tester) async {
      final handle = tester.ensureSemantics();
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      final sounding = h.playback.state;
      final c = FurqanColors.of(AppLook.light);
      void dot(Color color, String said) {
        final box = tester.widget<DecoratedBox>(
          find.descendant(
            of: key('now-dot'),
            matching: find.byType(DecoratedBox),
          ),
        );
        expect((box.decoration as BoxDecoration).color, color);
        expect(find.semantics.byLabel(RegExp('$said\$')), findsOne);
        expect(
          find.semantics.byLabel(RegExp('تُتلى الآن')),
          color == c.now ? findsOne : findsNothing,
        );
      }

      dot(c.now, 'الآية ٩، تُتلى الآن');
      for (final silent in [
        sounding.copyWith(isPlaying: false, isPaused: true),
        sounding.copyWith(isWaiting: true),
        sounding.copyWith(
          isPlaying: false,
          error: 'boom',
          failure: PlaybackFailure.offline,
        ),
      ]) {
        h.playback.push(silent);
        await tester.pumpAndSettle();
        dot(c.ink, 'التلاوة عند الآية ٩');
      }
      handle.dispose();
      await closeReader(tester);
    });

    testWidgets('a swipe leaves it and the slot leads back', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await turn(tester);
      expect(h.mushaf.state.followPlayback, isFalse);
      expect(find.text('العودة إلى الآية المتلوّة'), findsOneWidget);
      await tap(tester, key('slot-follow'));
      expect(h.mushaf.state.currentPage, 294);
      expect(h.mushaf.state.followPlayback, isTrue);
      await closeReader(tester);
    });

    testWidgets('a tap on its notification comes back to it', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await turn(tester);
      nowPlayingResume.add(null);
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 294);
      await closeReader(tester);
    });

    testWidgets('a tap on its notification closes the open ayah', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 15));
      await tester.pumpAndSettle();
      await hold(tester, 294, id(18, 9));
      h.playback.recite(id(18, 16));
      await tester.pumpAndSettle();
      expect(key('tafsir-text'), findsOneWidget);
      nowPlayingResume.add(null);
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 295);
      expect(h.mushaf.state.selectedAyah, isNull);
      expect(key('tafsir-text'), findsNothing);
      expect(key('slot-player'), findsOneWidget);
      h.playback.recite(firstOf(296));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 296);
      await closeReader(tester);
    });

    testWidgets('a tap on its notification does not drop a video in the '
        'making', (tester) async {
      final share = registerFakeAyahShare();
      addTearDown(GetIt.instance.unregister<AyahShareCubit>);
      share.composeReel.completer = Completer();
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      Future<void> press(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        for (var i = 0; i < 8; i++) {
          await tester.pump(const Duration(milliseconds: 80));
        }
      }

      final router = GoRouter.of(tester.element(find.byType(ReaderSlot)));
      await press(key('slot-more'));
      await press(find.text('مشاركة'));
      await press(find.text('فيديو'));
      await press(find.text('مشاركة الفيديو'));
      expect(find.text('جارٍ تجهيز الفيديو'), findsOneWidget);
      openNowPlaying(router, id(18, 9));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('إيقاف تجهيز الفيديو؟'), findsOneWidget);
      expect(share.composeReel.cancels, 0);
      expect(h.mushaf.state.selectedAyah, id(18, 10));
      await press(key('reel-stop'));
      expect(share.composeReel.cancels, 1);
      await press(find.text('مشاركة'));
      expect(find.byType(AyahShareSheet), findsOneWidget);
      openNowPlaying(router, id(18, 9));
      await tester.pumpAndSettle();
      expect(find.byType(AyahShareSheet), findsNothing);
      expect(h.mushaf.state.selectedAyah, isNull);
      expect(key('slot-player'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('a page turned early is followed again once it is reached', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 15));
      await tester.pumpAndSettle();
      await turn(tester);
      expect(key('slot-follow'), findsOneWidget);
      h.playback.recite(id(18, 16));
      await tester.pumpAndSettle();
      expect(key('slot-follow'), findsNothing);
      expect(h.mushaf.state.followPlayback, isTrue);
      h.playback.recite(firstOf(296));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 296);
      await closeReader(tester);
    });

    testWidgets('an ayah chosen on that page holds it until it is closed', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 15));
      await tester.pumpAndSettle();
      await turn(tester);
      h.mushaf.select(id(18, 17));
      await tester.pumpAndSettle();
      h.playback.recite(id(18, 16));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.followPlayback, isFalse);
      await tap(tester, key('head-close'));
      expect(h.mushaf.state.followPlayback, isTrue);
      expect(key('slot-follow'), findsNothing);
      await closeReader(tester);
    });

    testWidgets('looking at another ayah holds the page, closing it follows', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      h.mushaf.select(id(18, 12));
      await tester.pumpAndSettle();
      h.playback.recite(id(18, 16));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 294);
      expect(h.mushaf.state.selectedAyah, id(18, 12));
      expect(key('slot-toggle'), findsOneWidget);
      await tap(tester, key('head-close'));
      expect(h.mushaf.state.currentPage, 295);
      expect(key('slot-follow'), findsNothing);
      await closeReader(tester);
    });

    testWidgets(
      'closing it follows to the last ayah heard, not to the one that '
      'failed',
      (tester) async {
        final h = await pumpMushafPage(tester, kahf);
        h.playback.recite(id(18, 9));
        await tester.pumpAndSettle();
        h.mushaf.select(id(18, 12));
        await tester.pumpAndSettle();
        h.playback.recite(id(18, 20));
        await tester.pumpAndSettle();
        h.playback.push(
          PlaybackState(
            currentAyah: id(18, 20),
            requestedAyah: id(18, 21),
            error: 'boom',
            failure: PlaybackFailure.offline,
          ),
        );
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 294);
        await tap(tester, key('head-close'));
        expect(h.mushaf.state.currentPage, 295);
        await closeReader(tester);
      },
    );

    testWidgets('a failure says which ayah and offers retry and an end', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.push(
        PlaybackState(
          currentAyah: id(18, 10),
          requestedAyah: id(18, 10),
          error: 'boom',
          failure: PlaybackFailure.offline,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تشغيل الآية ١٠'), findsOneWidget);
      expect(find.text('boom'), findsNothing);
      await tap(tester, key('slot-retry'));
      expect(h.playback.retryCalls, 1);
      await tap(tester, key('slot-end'));
      expect(h.playback.stopCalls, 1);
      expect(key('slot-end'), findsNothing);
      expect(key('slot-listen'), findsOneWidget);
      await closeReader(tester);
    });

    for (final away in [false, true]) {
      testWidgets(
        'a failure is said ${away ? 'away from the voice' : 'over the controls'}',
        (tester) async {
          final h = await pumpMushafPage(tester, kahf);
          h.playback.recite(id(18, 9));
          await tester.pumpAndSettle();
          if (away) {
            await turn(tester);
          } else {
            await tester.tapAt(middle);
            await tester.pumpAndSettle();
            expect(find.text('أماكني').hitTestable(), findsOneWidget);
          }
          h.playback.fail();
          await tester.pumpAndSettle();
          expect(find.text('تعذّر تشغيل الآية ٩'), findsOneWidget);
          expect(key('slot-retry'), findsOneWidget);
          expect(key('slot-end'), away ? findsNothing : findsOneWidget);
          expect(key('slot-follow'), away ? findsOneWidget : findsNothing);
          if (away) {
            expect(
              tester.getSize(find.byType(ReaderSlot)).height,
              readerSlotHeight,
            );
          }
          expect(tester.takeException(), isNull);
          await closeReader(tester);
        },
      );
    }

    testWidgets('a failure while an ayah is open is said, with a retry', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      h.mushaf.select(id(18, 9));
      await tester.pumpAndSettle();
      h.playback.fail();
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تشغيل الآية ٩'), findsOneWidget);
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(h.playback.retryCalls, 1);
      expect(find.text('تعذّر تشغيل الآية ٩'), findsNothing);
      expect(h.mushaf.state.selectedAyah, id(18, 9));
      await closeReader(tester);
    });

    testWidgets('the way back leads to an ayah that failed too', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await turn(tester);
      h.playback.fail();
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 295);
      await tap(tester, key('slot-follow'));
      expect(h.mushaf.state.currentPage, 294);
      await closeReader(tester);
    });

    for (final fromPlayer in [false, true]) {
      testWidgets('the way back leads to the one that failed, not to the last '
          'one heard${fromPlayer ? ', from the player' : ''}', (tester) async {
        final h = await pumpMushafPage(tester, kahf, reduceMotion: false);
        h.playback.recite(id(18, 20));
        await tester.pumpAndSettle();
        await turn(tester);
        await turn(tester);
        h.playback.push(
          PlaybackState(
            currentAyah: id(18, 20),
            requestedAyah: id(18, 21),
            error: 'boom',
            failure: PlaybackFailure.offline,
          ),
        );
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 297);
        if (fromPlayer) {
          nowPlayingResume.add(null);
          await tester.pumpAndSettle();
        } else {
          await tap(tester, key('slot-follow'));
        }
        expect(h.mushaf.state.currentPage, 296);
        await closeReader(tester);
      });
    }

    testWidgets('with a screen reader a failure takes the place of a message '
        'and goes when the voice is back', (tester) async {
      final h = await pumpMushafPage(tester, kahf, accessible: true);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await tap(tester, key('head-marker'));
      await tap(tester, key('marker-put-wird'));
      expect(find.text('تراجع'), findsOneWidget);
      h.playback.fail();
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تشغيل الآية ٩'), findsOneWidget);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تشغيل الآية ٩'), findsNothing);
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      h.playback.fail();
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تشغيل الآية ٩'), findsOneWidget);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تشغيل الآية ٩'), findsNothing);
      await closeReader(tester);
    });

    testWidgets('a technical cause is never shown', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.push(
        PlaybackState(
          currentAyah: id(18, 10),
          requestedAyah: id(18, 10),
          error: '(0) Source error',
          failure: PlaybackFailure.unknown,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Source error'), findsNothing);
      expect(find.text('حدث خطأ غير متوقع.'), findsOneWidget);
      await closeReader(tester);
    });

    for (final (heard, failed) in [
      (id(18, 15), id(18, 16)),
      (id(18, 10), id(67, 1)),
    ]) {
      testWidgets(
        'holding ${heard.ayah} stays when ${failed.surah}:${failed.ayah} failed',
        (tester) async {
          final h = await pumpMushafPage(tester, kahf);
          h.playback.recite(heard);
          await tester.pumpAndSettle();
          h.playback.push(
            PlaybackState(
              currentAyah: heard,
              requestedAyah: failed,
              error: 'boom',
              failure: PlaybackFailure.offline,
            ),
          );
          await tester.pumpAndSettle();
          h.mushaf.select(heard);
          await tester.pumpAndSettle();
          expect(h.mushaf.state.currentPage, 294);
          expect(h.mushaf.state.selectedAyah, heard);
          await tap(tester, key('head-close'));
          expect(h.mushaf.state.currentPage, 294);
          h.playback.sound();
          await tester.pumpAndSettle();
          expect(
            h.mushaf.state.currentPage,
            QuranPageServiceImpl().getPageForAyah(failed.surah, failed.ayah),
          );
          await closeReader(tester);
        },
      );
    }

    testWidgets('loading is a still line with words, not a spinner', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.push(
        PlaybackState(requestedAyah: id(18, 10), isLoading: true),
      );
      await tester.pumpAndSettle();
      expect(key('slot-loading'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await closeReader(tester);
    });

    group('that is still loading', () {
      Future<MushafHarness> asked(WidgetTester tester) async {
        final h = await pumpMushafPage(tester, kahf);
        h.playback.slow = true;
        h.mushaf.select(id(18, 9));
        await tester.pumpAndSettle();
        await tap(tester, key('slot-listen'));
        expect(key('slot-loading'), findsOneWidget);
        return h;
      }

      testWidgets('does not pull a page turned by hand back', (tester) async {
        final h = await asked(tester);
        await turn(tester);
        h.playback.sound();
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 295);
        expect(find.text('العودة إلى الآية المتلوّة'), findsOneWidget);
        await tap(tester, key('slot-follow'));
        expect(h.mushaf.state.currentPage, 294);
        await closeReader(tester);
      });

      testWidgets('waits for an ayah opened before the first sound', (
        tester,
      ) async {
        final h = await asked(tester);
        await hold(tester, 294, id(18, 12));
        h.playback.sound();
        await tester.pumpAndSettle();
        h.playback.recite(id(18, 16));
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 294);
        expect(h.mushaf.state.selectedAyah, id(18, 12));
        await tap(tester, key('tafsir-close'));
        expect(h.mushaf.state.currentPage, 294);
        await tap(tester, key('head-close'));
        expect(h.mushaf.state.currentPage, 295);
        await closeReader(tester);
      });

      testWidgets('is left by a turn even when it fails and is tried again', (
        tester,
      ) async {
        final h = await asked(tester);
        h.playback.fail();
        await tester.pumpAndSettle();
        await turn(tester);
        h.playback.sound();
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 295);
        expect(key('slot-follow'), findsOneWidget);
        await closeReader(tester);
      });

      testWidgets('is named by the slot in place of the one before it', (
        tester,
      ) async {
        final h = await pumpMushafPage(tester, kahf);
        h.playback.recite(id(18, 9));
        await tester.pumpAndSettle();
        await turn(tester);
        h.playback.slow = true;
        h.mushaf.select(id(18, 17));
        await tester.pumpAndSettle();
        await tap(tester, key('slot-more'));
        await tap(tester, find.text('استماع من هنا'));
        await turn(tester);
        expect(find.text('الآية ١٧'), findsOneWidget);
        expect(find.text('صفحة ٢٩٥'), findsOneWidget);
        await tap(tester, key('slot-follow'));
        expect(h.mushaf.state.currentPage, 295);
        await closeReader(tester);
      });

      for (final (where, args, page) in [
        ('another page', kahf, 294),
        ('its own page', const MushafArgs(page: 562), 562),
      ]) {
        testWidgets('from elsewhere leaves a reader opened on $where', (
          tester,
        ) async {
          final playback = FakePlayback()..slow = true;
          await playback.playRange(start: id(67, 1), end: id(67, 30));
          final h = await pumpMushafPage(tester, args, playback: playback);
          if (page == 562) await turn(tester);
          final at = h.mushaf.state.currentPage;
          h.playback.sound();
          await tester.pumpAndSettle();
          expect(h.mushaf.state.currentPage, at);
          expect(key('slot-follow'), findsOneWidget);
          await closeReader(tester);
        });
      }
    });

    testWidgets('a new one started elsewhere leaves a reader opened where the '
        'old one was', (tester) async {
      final playback = FakePlayback()
        ..recite(id(18, 15))
        ..slow = true;
      await playback.playRange(start: id(67, 1), end: id(67, 30));
      final h = await pumpMushafPage(tester, kahf, playback: playback);
      h.playback.sound();
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 294);
      expect(key('slot-follow'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('a new one that failed elsewhere never turns the page', (
      tester,
    ) async {
      final playback = FakePlayback()
        ..recite(id(18, 15))
        ..slow = true;
      await playback.playRange(start: id(67, 1), end: id(67, 30));
      playback.fail();
      final h = await pumpMushafPage(tester, kahf, playback: playback);
      h.mushaf.select(id(18, 9));
      await tester.pumpAndSettle();
      await tap(tester, key('head-close'));
      expect(h.mushaf.state.currentPage, 294);
      await closeReader(tester);
    });

    testWidgets('an ayah opened where the old one stood stays chosen', (
      tester,
    ) async {
      final playback = FakePlayback()
        ..recite(id(18, 10))
        ..slow = true;
      await playback.playRange(start: id(67, 1), end: id(67, 30));
      final h = await pumpMushafPage(
        tester,
        MushafArgs.focus(id(18, 10)),
        playback: playback,
      );
      expect(h.mushaf.state.selectedAyah, id(18, 10));
      await closeReader(tester);
    });

    testWidgets('the controls stay when a streamed ayah gives way to a kept '
        'one', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      void at(int ayah, {required bool streamed}) => h.playback.push(
        PlaybackState(
          currentAyah: id(18, ayah),
          requestedAyah: id(18, ayah),
          isPlaying: true,
          playedFromNetwork: streamed,
        ),
      );
      at(9, streamed: true);
      await tester.pumpAndSettle();
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(find.text('أماكني').hitTestable(), findsOneWidget);
      at(10, streamed: false);
      await tester.pumpAndSettle();
      expect(find.text('أماكني').hitTestable(), findsOneWidget);
      at(11, streamed: true);
      await tester.pumpAndSettle();
      expect(find.text('أماكني').hitTestable(), findsOneWidget);
      await closeReader(tester);
    });

    for (final page in [294, 295]) {
      final args = MushafArgs(page: page);
      PlaybackState between({bool failed = false}) => PlaybackState(
        currentAyah: id(18, 15),
        requestedAyah: id(18, 16),
        isLoading: !failed,
        isWaiting: !failed,
        error: failed ? 'boom' : null,
        failure: failed ? PlaybackFailure.offline : null,
      );

      testWidgets('opened on $page while the voice crosses to 295, '
          'it goes with the voice', (tester) async {
        final h = await pumpMushafPage(
          tester,
          args,
          playback: FakePlayback(between()),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(key('slot-follow'), findsNothing);
        h.playback.sound();
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 295);
        expect(key('slot-follow'), findsNothing);
        await closeReader(tester);
      });

      testWidgets('opened on $page after the crossing to 295 failed, '
          'it says which ayah', (tester) async {
        await pumpMushafPage(
          tester,
          args,
          playback: FakePlayback(between(failed: true)),
        );
        expect(find.text('تعذّر تشغيل الآية ١٦'), findsOneWidget);
        await closeReader(tester);
      });
    }

    testWidgets('streaming ends with one download offer', (tester) async {
      final h = await pumpMushafPage(
        tester,
        kahf,
        settings: FakeSettings(downloadHintSeen: false),
      );
      h.playback.push(
        PlaybackState(
          currentAyah: id(18, 10),
          requestedAyah: id(18, 10),
          isPlaying: true,
          playedFromNetwork: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('تنزيل'), findsNothing);
      h.playback.push(const PlaybackState());
      await tester.pumpAndSettle();
      await tap(tester, find.text('تنزيل'));
      expect(h.downloads.downloads.single.$2, 18);
      expect(h.settings.state.settingsModel.downloadHintSeen, isTrue);
      await closeReader(tester);
    });
  });

  testWidgets('a surah kept while it was heard is not offered', (tester) async {
    final h = await pumpMushafPage(
      tester,
      kahf,
      settings: FakeSettings(downloadHintSeen: false),
    );
    h.playback.push(
      PlaybackState(
        currentAyah: id(18, 10),
        requestedAyah: id(18, 10),
        isPlaying: true,
        playedFromNetwork: true,
      ),
    );
    await tester.pumpAndSettle();
    h.downloads.keep(h.playback.state.reciter, 18);
    h.playback.push(const PlaybackState());
    await tester.pumpAndSettle();
    expect(find.text('تنزيل'), findsNothing);
    await closeReader(tester);
  });

  group('under another page', () {
    testWidgets('a recitation started there leaves the page alone', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      await tap(tester, key('head-search'));
      h.playback.recite(id(67, 1));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 294);
      await back(tester);
      expect(h.mushaf.state.currentPage, 294);
      expect(artOf(tester, 294).left, greaterThan(0));
      expect(find.text('العودة إلى الآية المتلوّة'), findsOneWidget);
      await tap(tester, key('slot-follow'));
      expect(h.mushaf.state.currentPage, 562);
      await closeReader(tester);
    });

    for (final chosen in [false, true]) {
      testWidgets('its own recitation is followed again on the way back'
          '${chosen ? ', with the ayah chosen' : ''}', (tester) async {
        final h = await pumpMushafPage(tester, kahf);
        h.playback.recite(id(18, 15));
        await tester.pumpAndSettle();
        if (chosen) h.mushaf.select(id(18, 15));
        await tester.pumpAndSettle();
        await tap(tester, key('head-search'));
        h.playback.recite(id(18, 16));
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 294);
        await back(tester);
        expect(h.mushaf.state.currentPage, 295);
        expect(artOf(tester, 295).left, greaterThan(0));
        expect(h.mushaf.state.selectedAyah, chosen ? id(18, 16) : null);
        expect(key('slot-follow'), findsNothing);
        h.playback.recite(firstOf(296));
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 296);
        await closeReader(tester);
      });

      testWidgets('a new recitation started there leaves its page'
          '${chosen ? ' and closes the ayah recited before' : ''}', (
        tester,
      ) async {
        final h = await pumpMushafPage(tester, kahf);
        await h.playback.playRange(start: id(18, 15), end: id(18, 110));
        await tester.pumpAndSettle();
        if (chosen) h.mushaf.select(id(18, 15));
        await tester.pumpAndSettle();
        await tap(tester, key('head-search'));
        await h.playback.playRange(start: id(67, 1), end: id(67, 30));
        await tester.pumpAndSettle();
        await back(tester);
        expect(h.mushaf.state.currentPage, 294);
        expect(h.mushaf.state.selectedAyah, isNull);
        expect(key('slot-follow'), findsOneWidget);
        await closeReader(tester);
      });
    }

    for (final leave in ['back', 'home']) {
      testWidgets('it can be left at once by $leave', (tester) async {
        final h = await pumpMushafPage(tester, kahf);
        leave == 'back'
            ? await tap(tester, key('head-back'))
            : GoRouter.of(
                tester.element(key('head-back')),
              ).go(AppRouter.homePath);
        await tester.pumpAndSettle();
        h.playback.recite(id(67, 1));
        await tester.pumpAndSettle();
        expect(find.text('at ${AppRouter.homePath}'), findsOneWidget);
      });
    }

    testWidgets('a page left by hand there stays left', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await turn(tester);
      await tap(tester, key('head-search'));
      h.playback.recite(id(18, 10));
      await tester.pumpAndSettle();
      await back(tester);
      expect(h.mushaf.state.currentPage, 295);
      expect(key('slot-follow'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('an ayah left open goes on holding the page', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      h.mushaf.select(id(18, 12));
      await tester.pumpAndSettle();
      await tap(tester, key('head-search'));
      h.playback.recite(id(18, 16));
      await tester.pumpAndSettle();
      await back(tester);
      expect(h.mushaf.state.currentPage, 294);
      expect(h.mushaf.state.selectedAyah, id(18, 12));
      await tap(tester, key('head-close'));
      expect(h.mushaf.state.currentPage, 295);
      await closeReader(tester);
    });

    testWidgets('a recitation from there that passes its page does not take '
        'it along', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.mushaf.select(id(18, 12));
      await tester.pumpAndSettle();
      await tap(tester, key('head-search'));
      await h.playback.playRange(start: id(18, 1), end: id(18, 110));
      for (final ayah in [11, 12, 13, 16]) {
        h.playback.recite(id(18, ayah));
        await tester.pumpAndSettle();
      }
      await back(tester);
      expect(h.mushaf.state.currentPage, 294);
      expect(h.mushaf.state.selectedAyah, id(18, 12));
      await tap(tester, key('head-close'));
      expect(h.mushaf.state.currentPage, 294);
      expect(key('slot-follow'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('it goes on following while the recitation is on its page', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      await tap(tester, key('head-search'));
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await back(tester);
      expect(key('slot-follow'), findsNothing);
      h.playback.recite(id(18, 16));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 295);
      await closeReader(tester);
    });

    testWidgets('a tap on the notification moves only the reader shown', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await turn(tester);
      await tap(tester, key('head-search'));
      nowPlayingResume.add(null);
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 295);
      final at = tester.element(find.text('at ${AppRouter.searchPath}'));
      openNowPlaying(GoRouter.of(at), id(18, 9));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 294);
      expect(artOf(tester, 294).left, greaterThan(0));
      await closeReader(tester);
    });

    for (final (sheet, opener) in [
      ('its index', 'head-title'),
      ('the player', 'slot-player'),
    ]) {
      testWidgets('$sheet is its own and lets it follow', (tester) async {
        final h = await pumpMushafPage(tester, kahf);
        h.playback.recite(id(18, 15));
        await tester.pumpAndSettle();
        await tap(tester, key(opener));
        expect(find.byType(BottomSheet), findsOneWidget);
        h.playback.recite(id(18, 16));
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 295);
        expect(h.mushaf.state.followPlayback, isTrue);
        await closeReader(tester);
      });
    }
  });

  group('a jump', () {
    testWidgets('keeps its way back until a page is turned by hand', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      await jumpTo(tester, '٥٠');
      expect(h.mushaf.state.currentPage, 50);
      expect(find.text('العودة إلى صفحة ٢٩٤'), findsOneWidget);
      await tester.pump(const Duration(minutes: 5));
      expect(key('slot-return'), findsOneWidget);
      await jumpTo(tester, '٦٠');
      expect(find.text('العودة إلى صفحة ٢٩٤'), findsOneWidget);
      await tap(tester, key('slot-return'));
      expect(h.mushaf.state.currentPage, 294);
      expect(key('slot-return'), findsNothing);
      await jumpTo(tester, '٥٠');
      await turn(tester);
      expect(h.mushaf.state.currentPage, 51);
      expect(key('slot-return'), findsNothing);
      await closeReader(tester);
    });

    testWidgets('in a recitation one tap leaves it and shows the controls', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      await jumpTo(tester, '٥٠');
      expect(h.mushaf.state.jumpFrom, 294);
      expect(find.text('أماكني').hitTestable(), findsNothing);
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(h.mushaf.state.jumpFrom, isNull);
      expect(find.text('أماكني').hitTestable(), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('البقاء هنا drops the way back', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      await jumpTo(tester, '٥٠');
      await tap(tester, find.text('البقاء هنا'));
      expect(h.mushaf.state.currentPage, 50);
      expect(h.mushaf.state.jumpFrom, isNull);
      await closeReader(tester);
    });

    testWidgets('and leaving the recitation say the way back, once', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = await pumpMushafPage(tester, kahf);
      final live = find.semantics.byPredicate(
        (node) => node.flagsCollection.isLiveRegion,
      );
      SemanticsNode said() => live.evaluate().single;
      String words() => said().getSemanticsData().label;
      await jumpTo(tester, '٥٠');
      expect(words(), 'العودة إلى صفحة ٢٩٤');
      await tap(tester, key('slot-return'));
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      expect(live, findsNothing);
      await turn(tester);
      final way = said().id;
      expect(words(), 'العودة إلى الآية المتلوّة');
      h.playback.recite(id(18, 10));
      await tester.pumpAndSettle();
      expect(find.text('الآية ١٠'), findsOneWidget);
      expect(said().id, way);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
      await closeReader(tester);
    });

    testWidgets('a word no surah has goes to the search with the word', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      await tap(tester, key('head-title'));
      await tester.enterText(find.byType(TextField), 'فتية');
      await tester.pump();
      await tap(tester, key('index-search'));
      expect(h.pushed, contains((AppRouter.searchPath, 'فتية')));
      await closeReader(tester);
    });

    testWidgets('a saved ayah in أماكني opens on its page, chosen', (
      tester,
    ) async {
      final h = await pumpMushafPage(
        tester,
        kahf,
        places: [savedPlace(id(2, 255))],
      );
      await tap(tester, find.text('أماكني'));
      await tap(tester, find.textContaining('البقرة، الآية ٢٥٥'));
      expect(h.mushaf.state.currentPage, 42);
      expect(h.mushaf.state.selectedAyah, id(2, 255));
      expect(find.text('العودة إلى صفحة ٢٩٤'), findsOneWidget);
      expect(key('slot-tafsir'), findsNothing);
      await tap(tester, find.text('البقاء هنا'));
      expect(h.mushaf.state.selectedAyah, id(2, 255));
      expect(key('slot-tafsir'), findsOneWidget);
      expect(key('slot-return'), findsNothing);
      await closeReader(tester);
    });

    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 1.3, 2.0]) {
        testWidgets('to an ayah keeps the pause, ${scale}x in $locale', (
          tester,
        ) async {
          final h = await pumpMushafPage(
            tester,
            kahf,
            locale: locale,
            textScale: scale,
          );
          h.playback.recite(id(18, 9));
          await tester.pumpAndSettle();
          h.mushaf.jumpTo(42, focus: id(2, 255));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(key('slot-return'), findsOneWidget);
          whole(tester, find.byType(ReaderSlot), 'return');
          await tap(tester, key('slot-toggle'));
          expect(h.playback.pauseCalls, 1);
          await closeReader(tester);
        });
      }
    }

    testWidgets('a long press gives the ayah it chose its actions', (
      tester,
    ) async {
      final h = await pumpMushafPage(
        tester,
        kahf,
        places: [savedPlace(id(2, 255))],
        settings: FakeSettings(tapAction: LeafTapAction.options),
      );
      Future<void> go() async {
        await tap(tester, find.text('أماكني'));
        await tap(tester, find.textContaining('البقرة، الآية ٢٥٥'));
      }

      await go();
      await hold(tester, 42, id(2, 255));
      expect(key('slot-tafsir'), findsOneWidget);
      await tap(tester, key('head-close'));
      expect(key('slot-return'), findsOneWidget);
      await tap(tester, key('slot-return'));
      expect(h.mushaf.state.currentPage, 294);
      await go();
      await turn(tester);
      expect(key('slot-return'), findsNothing);
      expect(h.mushaf.state.jumpFrom, isNull);
      await closeReader(tester);
    });
  });

  group('the head', () {
    testWidgets('names the place and leads to search and the marker', (
      tester,
    ) async {
      final h = await pumpMushafPage(
        tester,
        kahf,
        places: [fasilPlace(FasilSlot.wird, id(18, 10))],
      );
      expect(find.text('سورة الكهف، الجزء ١٥'), findsOneWidget);
      expect(find.text('صفحة ٢٩٤، الحزب ٣٠'), findsOneWidget);
      await tap(tester, key('head-marker'));
      expect(find.text('وضع فاصل في صفحة ٢٩٤'), findsOneWidget);
      await tap(tester, key('marker-put-hifz'));
      expect(h.fawasil.state.slots[FasilSlot.hifz]!.ayah, id(18, 5));
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      await tap(tester, key('head-search'));
      expect(h.pushed, contains((AppRouter.searchPath, null)));
      await closeReader(tester);
    });

    testWidgets('a screen reader keeps the controls and gets page buttons', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf, accessible: true);
      await tester.tapAt(middle);
      await tester.pumpAndSettle();
      expect(key('slot-listen'), findsOneWidget);
      await tap(tester, key('head-next-page'));
      expect(h.mushaf.state.currentPage, 295);
      await tap(tester, key('head-previous-page'));
      expect(h.mushaf.state.currentPage, 294);
      await closeReader(tester);
    });

    testWidgets('with a screen reader a message can be closed', (tester) async {
      final h = await pumpMushafPage(tester, kahf, accessible: true);
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      await tap(tester, key('slot-save'));
      await tester.pump(const Duration(minutes: 1));
      expect(key('slot-action'), findsOneWidget);
      await tap(tester, find.byTooltip('إغلاق'));
      expect(key('slot-listen'), findsOneWidget);
      expect(h.saved.state.contains(id(18, 10)), isTrue);
      await closeReader(tester);
    });

    testWidgets('without one a message has only its action', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      await tap(tester, key('slot-save'));
      expect(find.byTooltip('إغلاق'), findsNothing);
      await closeReader(tester);
    });

    testWidgets('with a screen reader the controls stay in a recitation', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf, accessible: true);
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      expect(key('slot-player'), findsOneWidget);
      expect(find.text('الفهرس'), findsOneWidget);
      expect(find.text('أماكني'), findsOneWidget);
      await tap(tester, find.text('العرض'));
      expect(find.byType(DisplaySheet), findsOneWidget);
      await back(tester);
      await tap(tester, key('head-next-page'));
      expect(key('slot-follow'), findsOneWidget);
      expect(find.text('العرض'), findsOneWidget);
      await closeReader(tester);
    });

    testWidgets('a first ayah is read without the basmala', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpMushafPage(tester, const MushafArgs(page: 604));
      for (final surah in [112, 113, 114]) {
        expect(
          find.semantics.byLabel('${verseWithoutBasmala(surah, 1)}، الآية ١'),
          findsOneWidget,
        );
      }
      handle.dispose();
      await closeReader(tester);
    });

    testWidgets('every ayah is a node that reads itself', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpMushafPage(tester, kahf, places: [savedPlace(id(18, 10))]);
      expect(
        find.semantics.byLabel(RegExp('الآية ١٠، محفوظة')),
        findsOneWidget,
      );
      expect(find.semantics.byLabel(RegExp('الآية ١١\$')), findsOneWidget);
      handle.dispose();
      await closeReader(tester);
    });
  });

  group('scroll', () {
    FakeSettings scroll() => FakeSettings(mode: MushafReadingMode.scroll);

    testWidgets('opens on its page, and a drag moves the number', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf, settings: scroll());
      expect(find.byType(PageView), findsNothing);
      expect(artOf(tester, 294).width, closeTo(308 * 1536 / 1328, .5));
      await tester.drag(find.byType(ListView), const Offset(0, -620));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 295);
      expect(key('slot-listen'), findsNothing);
      await closeReader(tester);
    });

    testWidgets('the tafsir never covers its ayah', (tester) async {
      final h = await pumpMushafPage(tester, kahf, settings: scroll());
      h.mushaf.select(id(18, 15));
      await tester.pumpAndSettle();
      await tap(tester, key('slot-tafsir'));
      expect(
        ayahRect(tester, 294, id(18, 15)).bottom,
        lessThan(tester.getRect(key('tafsir-text')).top),
      );
      expect(h.mushaf.state.currentPage, 294);
      await closeReader(tester);
    });

    testWidgets('the marker sheet does not either', (tester) async {
      final h = await pumpMushafPage(tester, kahf, settings: scroll());
      h.mushaf.select(id(18, 15));
      await tester.pumpAndSettle();
      await tap(tester, key('slot-marker'));
      expect(
        ayahRect(tester, 294, id(18, 15)).bottom,
        lessThan(tester.getTopLeft(find.byType(MarkerSheet)).dy + 2),
      );
      await closeReader(tester);
    });

    testWidgets('a change of reading mode keeps the page', (tester) async {
      final settings = scroll();
      final h = await pumpMushafPage(tester, kahf, settings: settings);
      settings.updateReadingMode(MushafReadingMode.page);
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 294);
      expect(artOf(tester, 294).left, greaterThan(-100));
      await turn(tester);
      settings.updateReadingMode(MushafReadingMode.scroll);
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 295);
      expect(artOf(tester, 295).top, lessThan(200));
      await closeReader(tester);
    });
  });

  group('sizes', () {
    testWidgets('landscape scrolls with one line in the head', (tester) async {
      final h = await pumpMushafPage(tester, kahf, size: const Size(780, 360));
      expect(find.byType(ListView), findsOneWidget);
      expect(
        find.text('سورة الكهف، صفحة ٢٩٤، الجزء ١٥، الحزب ٣٠'),
        findsOneWidget,
      );
      h.mushaf.select(id(18, 13));
      await tester.pumpAndSettle();
      expect(h.mushaf.state.currentPage, 294);
      expect(
        ayahRect(tester, 294, id(18, 13)).bottom,
        lessThan(slotTop(tester) + 2),
      );
      await tester.tapAt(const Offset(390, 100));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(390, 100));
      await tester.pumpAndSettle();
      expect(find.byType(ReaderSlot), findsNothing);
      await closeReader(tester);
    });

    group('landscape shows', () {
      const wide = Size(780, 360);

      void shown(WidgetTester tester, int page, AyahIdentifier ayah) {
        final lines = ayahRect(tester, page, ayah);
        expect(lines.bottom, lessThan(slotTop(tester) + 2));
        expect(
          lines.top,
          greaterThan(tester.getBottomLeft(find.byType(ReaderHead)).dy - 2),
        );
      }

      testWidgets('the recited ayah above the player', (tester) async {
        final h = await pumpMushafPage(tester, kahf, size: wide);
        h.playback.recite(id(18, 13));
        await tester.pumpAndSettle();
        shown(tester, 294, id(18, 13));
        await closeReader(tester);
      });

      testWidgets('the recited ayah of a page reached early', (tester) async {
        final h = await pumpMushafPage(tester, kahf, size: wide);
        h.playback.recite(id(18, 15));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(h.mushaf.state.currentPage, 295);
        expect(h.mushaf.state.followPlayback, isFalse);
        final low = boundsOf(295).last.ayah;
        h.playback.recite(low);
        await tester.pumpAndSettle();
        shown(tester, 295, low);
        await closeReader(tester);
      });

      testWidgets('the end of the mushaf above the player', (tester) async {
        final h = await pumpMushafPage(
          tester,
          const MushafArgs(page: 604),
          size: wide,
        );
        h.playback.recite(id(114, 6));
        await tester.pumpAndSettle();
        shown(tester, 604, id(114, 6));
        await closeReader(tester);
      });

      testWidgets('the ayah the reader was opened on', (tester) async {
        final h = await pumpMushafPage(
          tester,
          MushafArgs.focus(id(18, 15)),
          size: wide,
        );
        shown(tester, 294, id(18, 15));
        expect(h.mushaf.state.currentPage, 294);
        await closeReader(tester);
      });

      testWidgets('the chosen ayah after the phone is turned', (tester) async {
        final h = await pumpMushafPage(tester, kahf);
        h.mushaf.select(id(18, 15));
        await tester.pumpAndSettle();
        tester.view.physicalSize = wide;
        await tester.pumpAndSettle();
        shown(tester, 294, id(18, 15));
        await closeReader(tester);
      });

      testWidgets('the recited ayah on the way back to it', (tester) async {
        final h = await pumpMushafPage(tester, kahf, size: wide);
        h.playback.recite(id(18, 15));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -1600));
        await tester.pumpAndSettle();
        expect(h.mushaf.state.followPlayback, isFalse);
        await tap(tester, key('slot-follow'));
        expect(h.mushaf.state.currentPage, 294);
        shown(tester, 294, id(18, 15));
        await closeReader(tester);
      });
    });

    testWidgets('a tablet keeps the index beside the page', (tester) async {
      final h = await pumpMushafPage(tester, kahf, size: const Size(800, 1200));
      expect(key('mushaf-line'), findsOneWidget);
      await tap(tester, key('index-surah-19'));
      expect(h.mushaf.state.currentPage, 305);
      expect(h.mushaf.state.jumpFrom, 294);
      await closeReader(tester);
    });

    testWidgets('the index of a tablet has no gap at the end', (tester) async {
      await pumpMushafPage(
        tester,
        const MushafArgs(page: 604),
        size: const Size(800, 1200),
      );
      final list = find.byType(AnchoredList);
      expect(
        tester.getRect(key('index-surah-114')).bottom,
        closeTo(tester.getRect(list).bottom, 3),
      );
      await tap(tester, find.text('الأجزاء'));
      expect(
        tester.getRect(key('index-juz-30')).bottom,
        closeTo(tester.getRect(list).bottom, 3),
      );
      await closeReader(tester);
    });

    for (final (locale, scale) in [('ar', 2.0), ('en', 2.0), ('en', 1.0)]) {
      testWidgets('every role fits at ${scale}x in $locale', (tester) async {
        final h = await pumpMushafPage(
          tester,
          kahf,
          locale: locale,
          textScale: scale,
          settings: FakeSettings(hintSeen: false),
        );
        void fine(String role) =>
            expect(tester.takeException(), isNull, reason: role);
        fine('hint');
        h.settings.markHintSeen();
        await tester.pumpAndSettle();
        fine('controls');
        h.mushaf.select(id(18, 15));
        await tester.pumpAndSettle();
        fine('ayah');
        final line = ayahRect(tester, 294, id(18, 15));
        expect(line.bottom, lessThan(slotTop(tester) + 3));
        await tap(tester, key('slot-more'));
        fine('more');
        await tap(tester, key('slot-less'));
        await tap(tester, key('slot-tafsir'));
        fine('tafsir');
        expect(
          ayahRect(tester, 294, id(18, 15)).bottom,
          lessThan(tester.getRect(key('tafsir-text')).top),
        );
        await tap(tester, key('tafsir-close'));
        await tap(tester, key('slot-save'));
        fine('message');
        h.mushaf.select(id(18, 0));
        await tester.pump(const Duration(seconds: 9));
        await tester.pumpAndSettle();
        fine('surah title');
        h.mushaf.clearSelection();
        h.playback.recite(id(18, 9));
        await tester.pumpAndSettle();
        fine('recitation');
        await turn(tester);
        fine('away');
        h.playback.push(const PlaybackState());
        await jumpTo(tester, '50');
        fine('return');
        await closeReader(tester);
      });
    }

    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 1.15, 1.3, 2.0]) {
        testWidgets('no label is cut at ${scale}x in $locale', (tester) async {
          final h = await pumpMushafPage(
            tester,
            kahf,
            locale: locale,
            textScale: scale,
          );
          final slot = find.byType(ReaderSlot);
          whole(tester, slot, 'controls');
          h.mushaf.select(id(18, 9));
          await tester.pumpAndSettle();
          await tap(tester, key('slot-save'));
          await tester.pump(const Duration(seconds: 9));
          await tester.pumpAndSettle();
          whole(tester, slot, 'saved ayah');
          h.playback.recite(id(18, 9));
          await tester.pumpAndSettle();
          await tap(tester, key('slot-more'));
          whole(tester, slot, 'more');
          await closeReader(tester);
        });
      }
    }

    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 1.15, 1.3, 2.0]) {
        testWidgets('the recited ayah is not cut at ${scale}x in $locale', (
          tester,
        ) async {
          final h = await pumpMushafPage(
            tester,
            const MushafArgs(page: 15),
            locale: locale,
            textScale: scale,
          );
          final slot = find.byType(ReaderSlot);
          final said = find.descendant(
            of: slot,
            matching: find.textContaining(locale == 'ar' ? 'الآية' : 'Ayah'),
          );
          h.playback.recite(id(2, 99));
          await tester.pumpAndSettle();
          final height = tester.getSize(slot).height;
          whole(tester, said, '99');
          h.playback.recite(id(2, 100));
          await tester.pumpAndSettle();
          whole(tester, said, '100');
          expect(tester.getSize(slot).height, height);
          h.playback.push(
            PlaybackState(
              currentAyah: id(2, 100),
              requestedAyah: id(2, 100),
              error: 'boom',
              failure: PlaybackFailure.offline,
            ),
          );
          await tester.pumpAndSettle();
          whole(tester, slot, 'failed');
          await turn(tester);
          expect(key('slot-follow'), findsOneWidget);
          whole(tester, slot, 'failed away');
          await closeReader(tester);
        });
      }
    }

    testWidgets('the English controls keep one line one step above default', (
      tester,
    ) async {
      await pumpMushafPage(tester, kahf, locale: 'en', textScale: 1.15);
      expect(tester.getSize(find.text('My places')).height, lessThan(22));
      await closeReader(tester);
    });

    for (final (size, scale) in [
      (const Size(360, 780), 2.0),
      (const Size(780, 360), 1.0),
      (const Size(780, 360), 2.0),
    ]) {
      testWidgets('the controls beside the player fit $size at $scale', (
        tester,
      ) async {
        final h = await pumpMushafPage(
          tester,
          kahf,
          size: size,
          textScale: scale,
          accessible: true,
        );
        h.playback.recite(id(18, 9));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('العرض').hitTestable(), findsOneWidget);
        h.playback.push(
          PlaybackState(
            currentAyah: id(18, 9),
            requestedAyah: id(18, 9),
            error: 'boom',
            failure: PlaybackFailure.offline,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('العرض').hitTestable(), findsOneWidget);
        await closeReader(tester);
      });
    }

    testWidgets('targets are 48 and labelled in every role', (tester) async {
      final handle = tester.ensureSemantics();
      final h = await pumpMushafPage(
        tester,
        kahf,
        places: [fasilPlace(FasilSlot.wird, id(18, 10))],
      );
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        for (final part in [ReaderHead, ReaderSlot]) {
          final buttons = find.descendant(
            of: find.byType(part),
            matching: find.byWidgetPredicate(
              (w) => w is InkResponse && w.onTap != null,
            ),
          );
          for (final button in buttons.evaluate()) {
            final size = button.size!;
            expect(size.width, greaterThanOrEqualTo(48));
            expect(size.height, greaterThanOrEqualTo(48));
          }
        }
      }

      await check();
      h.mushaf.select(id(18, 10));
      await tester.pumpAndSettle();
      await check();
      await tap(tester, key('slot-tafsir'));
      await check();
      await tap(tester, key('tafsir-close'));
      h.mushaf.clearSelection();
      h.playback.recite(id(18, 9));
      await tester.pumpAndSettle();
      await check();
      handle.dispose();
      await closeReader(tester);
    });
  });

  group('the screen', () {
    testWidgets('stays on while the setting is on', (tester) async {
      final h = await pumpMushafPage(tester, kahf);
      expect(h.wake.calls, [true]);
      h.settings.updateKeepScreenOn(false);
      await tester.pumpAndSettle();
      expect(h.wake.calls, [true, false]);
      await closeReader(tester);
    });

    testWidgets('dims by one layer and by none at full brightness', (
      tester,
    ) async {
      final h = await pumpMushafPage(tester, kahf);
      expect(key('reader-brightness-scrim'), findsNothing);
      h.settings.updatePageBrightness(.8);
      await tester.pumpAndSettle();
      final scrim = tester.widget<ColoredBox>(key('reader-brightness-scrim'));
      expect(scrim.color.a, closeTo(.2, .01));
      await closeReader(tester);
    });
  });

  testWidgets('a tafsir that is not on the phone says so and keeps reading', (
    tester,
  ) async {
    final tafsir = FakeTafsirCubit();
    final h = await pumpMushafPage(tester, kahf, tafsir: tafsir);
    await hold(tester, 294, id(18, 10));
    tafsir.push(TafsirFailed(id(18, 10), offline: true));
    await tester.pumpAndSettle();
    expect(find.textContaining('غير محفوظ على الهاتف'), findsOneWidget);
    await tap(tester, key('tafsir-retry'));
    expect(h.tafsir.retries, 1);
    expect(find.text(tafsirText), findsOneWidget);
    await closeReader(tester);
  });
}
