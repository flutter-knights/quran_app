import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/features/bookmarks/domain/entities/fasil_slot.dart';
import 'package:quran_app/features/bookmarks/domain/entities/place.dart';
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
