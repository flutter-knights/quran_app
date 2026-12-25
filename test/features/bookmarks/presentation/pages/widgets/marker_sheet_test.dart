import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/line/fasil_flag.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
import 'package:quran_app/features/bookmarks/presentation/pages/widgets/marker_sheet.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_args.dart';

import '../../../../../support/fonts.dart';
import '../../../../surah/presentation/pages/mushaf/mushaf_page_harness.dart';
import '../../../place_fakes.dart';

AyahIdentifier id(int s, int a) => AyahIdentifier(surah: s, ayah: a);
Finder key(String name) => find.byKey(ValueKey(name));

void main() {
  setUpAll(loadAppFonts);
  setUp(setUpMushafHarness);

  Future<MushafHarness> open(
    WidgetTester tester, {
    Iterable<Place> places = const [],
    AyahIdentifier? at,
    String locale = 'ar',
    double textScale = 1,
  }) async {
    final h = await pumpMushafPage(
      tester,
      const MushafArgs(page: 294),
      places: places,
      locale: locale,
      textScale: textScale,
    );
    if (at != null) {
      h.mushaf.select(at);
      await tester.pumpAndSettle();
    }
    await tester.tap(key(at == null ? 'head-marker' : 'slot-marker'));
    await tester.pumpAndSettle();
    return h;
  }

  Iterable<Key?> solid(WidgetTester tester) => tester
      .widgetList<AppButton>(find.byType(AppButton))
      .where((b) => b.kind == AppButtonKind.solid)
      .map((b) => b.key)
      .where((k) => '$k'.contains('marker-'));

  final near = fasilPlace(FasilSlot.wird, id(18, 1), at: DateTime.now());
  final far = fasilPlace(
    FasilSlot.hifz,
    id(67, 5),
    at: DateTime.now().subtract(const Duration(days: 1)),
  );

  testWidgets('one solid button, on the marker that is most likely', (
    tester,
  ) async {
    await open(tester, places: [near, far], at: id(18, 10));
    expect(find.text('وضع فاصل عند الكهف ١٠'), findsOneWidget);
    expect(solid(tester), [const ValueKey('marker-move-wird')]);
    expect(find.text('صفحة ٥٦٢، نُقل أمس'), findsOneWidget);
    expect(find.text('غير موضوع'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('moves, says so and undoes to the same place', (tester) async {
    final h = await open(tester, places: [near, far], at: id(18, 10));
    await tester.tap(key('marker-move-wird'));
    await tester.pumpAndSettle();
    expect(h.fawasil.state.slots[FasilSlot.wird]!.ayah, id(18, 10));
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(h.fawasil.state.slots[FasilSlot.wird], near);
    expect(h.places.places[near.id], near);
    await closeReader(tester);
  });

  testWidgets('a marker on this ayah can only be taken away, with undo', (
    tester,
  ) async {
    final here = fasilPlace(FasilSlot.wird, id(18, 10));
    final h = await open(tester, places: [here], at: id(18, 10));
    expect(key('marker-go-wird'), findsNothing);
    expect(key('marker-move-wird'), findsNothing);
    await tester.tap(key('marker-remove-wird'));
    await tester.pumpAndSettle();
    expect(h.fawasil.state.slots, isEmpty);
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(h.fawasil.state.slots, {FasilSlot.wird: here});
    await closeReader(tester);
  });

  testWidgets('انتقال jumps with the ayah chosen and a way back', (
    tester,
  ) async {
    final h = await open(tester, places: [far], at: id(18, 10));
    await tester.tap(key('marker-go-hifz'));
    await tester.pumpAndSettle();
    expect(h.mushaf.state.currentPage, 562);
    expect(h.mushaf.state.selectedAyah, id(67, 5));
    expect(h.mushaf.state.jumpFrom, 294);
    await closeReader(tester);
  });

  testWidgets('a flag in the margin opens the three without an ayah', (
    tester,
  ) async {
    await pumpMushafPage(
      tester,
      const MushafArgs(page: 294),
      places: [fasilPlace(FasilSlot.wird, id(18, 10))],
    );
    await tester.tap(key('flag-18:10'));
    await tester.pumpAndSettle();
    expect(find.text('الفواصل'), findsOneWidget);
    expect(key('marker-go-wird'), findsOneWidget);
    expect(key('marker-put-hifz'), findsNothing);
    expect(solid(tester), isEmpty);
    await closeReader(tester);
  });

  testWidgets('markers that cannot be read offer a retry and no writing', (
    tester,
  ) async {
    final h = await pumpMushafPage(
      tester,
      const MushafArgs(page: 294),
      places: [near],
      placesFail: true,
    );
    expect(h.fawasil.state.loadFailed, isTrue);
    await tester.tap(key('head-marker'));
    await tester.pumpAndSettle();
    expect(solid(tester), isEmpty);
    expect(find.text('غير موضوع'), findsNothing);
    expect(find.text('بلا موضع في المصحف'), findsNothing);
    for (final put in tester.widgetList<AppButton>(
      find.byWidgetPredicate((w) => '${w.key}'.contains('marker-put')),
    )) {
      expect(put.onPressed, isNull);
    }
    await tester.tap(key('marker-retry'));
    await tester.pumpAndSettle();
    expect(key('marker-retry'), findsNothing);
    expect(key('marker-move-wird'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('كل أماكني swaps in the same sheet and back', (tester) async {
    await open(tester, places: [near, far], at: id(18, 10));
    await tester.tap(key('marker-all'));
    await tester.pumpAndSettle();
    expect(find.text('أماكني'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);
    await tester.tap(find.byTooltip('رجوع').last);
    await tester.pumpAndSettle();
    expect(find.text('وضع فاصل عند الكهف ١٠'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('while the markers load it does not call them missing', (
    tester,
  ) async {
    final waiting = Completer<void>();
    await pumpMushafPage(
      tester,
      const MushafArgs(page: 294),
      places: [near],
      placesWait: waiting.future,
    );
    await tester.tap(key('head-marker'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(AppSkeleton), findsNWidgets(3));
    expect(find.text('غير موضوع'), findsNothing);
    waiting.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AppSkeleton), findsNothing);
    expect(find.text('الكهف ١'), findsOneWidget);
    await closeReader(tester);
  });

  testWidgets('back returns from كل أماكني, from a menu and from a name', (
    tester,
  ) async {
    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    final h = await open(tester, places: [near, far], at: id(18, 10));
    await tester.tap(key('marker-all'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('خيارات فاصل الورد'));
    await tester.pumpAndSettle();
    expect(key('place-rename'), findsOneWidget);
    await back();
    expect(find.text('أماكني'), findsOneWidget);
    await tester.tap(find.byTooltip('خيارات فاصل الورد'));
    await tester.pumpAndSettle();
    await tester.tap(key('place-rename'));
    await tester.pumpAndSettle();
    await back();
    expect(find.text('أماكني'), findsOneWidget);
    await back();
    expect(find.text('وضع فاصل عند الكهف ١٠'), findsOneWidget);
    await back();
    expect(find.byType(BottomSheet), findsNothing);
    expect(h.mushaf.state.selectedAyah, id(18, 10));
    await closeReader(tester);
  });

  testWidgets('إغلاق closes the sheet from any of its parts', (tester) async {
    await open(tester, places: [near, far], at: id(18, 10));
    await tester.tap(key('marker-all'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('خيارات فاصل الورد'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    await closeReader(tester);
  });

  testWidgets('a flag shows its whole name and says the whole of a long one', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(
      tester,
      places: [
        fasilPlace(
          FasilSlot.wird,
          id(18, 1),
          name: 'Reading with the family',
          at: DateTime.now(),
        ),
      ],
      locale: 'en',
    );
    for (final name in ['Memorisation', 'Reading with…']) {
      final text = tester.renderObject<RenderParagraph>(
        find.descendant(of: find.byType(FasilFlag), matching: find.text(name)),
      );
      expect(
        text.size.width,
        greaterThanOrEqualTo(text.getMaxIntrinsicWidth(double.infinity) - .01),
        reason: name,
      );
    }
    expect(
      find.semantics.byLabel(RegExp('^Reading with the family marker, ')),
      findsOneWidget,
    );
    handle.dispose();
    await closeReader(tester);
  });

  for (final (locale, scale) in [('ar', 2.0), ('en', 2.0), ('en', 1.0)]) {
    testWidgets('fits at ${scale}x in $locale', (tester) async {
      await open(
        tester,
        places: [near, far],
        at: id(18, 10),
        locale: locale,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await closeReader(tester);
    });
  }

  for (final locale in ['ar', 'en']) {
    for (final scale in [1.0, 1.15, 1.3, 2.0]) {
      testWidgets('no word is broken at ${scale}x in $locale', (tester) async {
        await open(
          tester,
          places: [
            fasilPlace(
              FasilSlot.wird,
              id(60, 1),
              name: 'Reading with the family',
              at: DateTime.now(),
            ),
          ],
          at: id(18, 10),
          locale: locale,
          textScale: scale,
        );
        final sheet = find.descendant(
          of: find.byType(MarkerSheet),
          matching: find.byType(RichText),
        );
        for (final text in tester.renderObjectList<RenderParagraph>(sheet)) {
          expect(
            text.size.width,
            greaterThanOrEqualTo(
              text.getMinIntrinsicWidth(double.infinity) - .01,
            ),
            reason: text.text.toPlainText(),
          );
        }
        await closeReader(tester);
      });
    }
  }

  testWidgets('the button stands beside the words only when they have room', (
    tester,
  ) async {
    Future<bool> beside(String locale, double scale) async {
      await open(tester, at: id(18, 10), locale: locale, textScale: scale);
      final flag = tester.getRect(
        find
            .descendant(
              of: find.byType(MarkerSheet),
              matching: find.byType(FasilFlag),
            )
            .at(1),
      );
      final button = tester.getRect(key('marker-put-hifz'));
      await closeReader(tester);
      return button.top < flag.bottom;
    }

    expect(await beside('ar', 1), isTrue);
    expect(await beside('ar', 1.3), isTrue);
    expect(await beside('en', 1), isTrue);
    expect(await beside('en', 1.3), isFalse);
    expect(await beside('ar', 2), isFalse);
  });

  testWidgets('targets are 48 and labelled', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, places: [near, far], at: id(18, 10));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    expect(
      find.semantics.byLabel('نقل فاصل الورد إلى الكهف ١٠'),
      findsOneWidget,
    );
    handle.dispose();
    await closeReader(tester);
  });
}
