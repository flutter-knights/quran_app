import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/core/helper%20functions/basmala_helpers.dart';
import 'package:quran_app/features/surah/presentation/utils/ayah_lines.dart';
import 'package:quran_app/features/surah/presentation/widgets/mushaf_lines.dart';

import '../../../../support/app_harness.dart';
import '../../mushaf_bounds_fixture.dart';

void main() {
  late AyahLinesStore store;

  setUp(
    () => store = AyahLinesStore(loadBounds: (page) async => boundsOf(page)),
  );

  Future<void> pumpLines(
    WidgetTester tester,
    Widget lines, {
    String locale = 'ar',
    double textScale = 1,
  }) async {
    await tester.pumpApp(
      Scaffold(
        body: Align(alignment: Alignment.topCenter, child: lines),
      ),
      locale: locale,
      textScale: textScale,
    );
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
  }

  testWidgets('says the reference and the bundled text while it loads', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpLines(tester, MushafLines(surah: 18, ayah: 10, store: store));

    expect(
      tester.getSemantics(find.byType(MushafLines)),
      matchesSemantics(
        label: 'الكهف، الآية ١٠. ${quran.getVerse(18, 10)}',
        isImage: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('English says the reference in English', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpLines(
      tester,
      MushafLines(surah: 18, ayah: 10, store: store),
      locale: 'en',
    );

    expect(
      tester.getSemantics(find.byType(MushafLines)).label,
      startsWith('Al Kahf, ayah 10. '),
    );
    handle.dispose();
  });

  testWidgets('a page shows its first ayah', (tester) async {
    expect(MushafLines.page(page: 294).ayah.surah, 18);
    expect(MushafLines.page(page: 294).ayah.ayah, 5);
    expect(MushafLines.page(page: 604).ayah.surah, 112);
    for (var page = 1; page <= 604; page++) {
      final ayah = MushafLines.page(page: page).ayah;
      expect(ayah.ayah, greaterThan(0), reason: 'page $page');
      expect(quran.getPageNumber(ayah.surah, ayah.ayah), page);
    }
  });

  testWidgets('a first ayah is read without the basmala before it', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    String spoken() => tester.getSemantics(find.byType(MushafLines)).label;
    await pumpLines(tester, MushafLines(surah: 112, ayah: 1, store: store));
    expect(spoken(), endsWith('. ${verseWithoutBasmala(112, 1)}'));
    await pumpLines(tester, MushafLines(surah: 1, ayah: 1, store: store));
    expect(spoken(), endsWith('. ${quran.getVerse(1, 1)}'));
    handle.dispose();
  });

  testWidgets('the printed lines take the full width and no text scale', (
    tester,
  ) async {
    await pumpLines(
      tester,
      MushafLines(surah: 18, ayah: 10, store: store),
      textScale: 2,
    );
    final waiting = tester.getSize(find.byType(MushafLines));
    await settle(tester);
    final shown = tester.getSize(find.byType(MushafLines));

    expect(store.held, 1);
    expect(shown.width, 360);
    expect(shown.height, closeTo(waiting.height, 3));
  });

  testWidgets('from an ayah it runs on over whole page lines', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpLines(tester, MushafLines(surah: 18, ayah: 10, store: store));
    await settle(tester);
    final two = tester.getSize(find.byType(MushafLines));
    await pumpLines(
      tester,
      MushafLines.from(key: UniqueKey(), surah: 18, ayah: 10, store: store),
    );
    final waiting = tester.getSize(find.byType(MushafLines));
    await settle(tester);
    final four = tester.getSize(find.byType(MushafLines));

    expect(four.width, 360);
    expect(four.height, greaterThan(two.height * 1.7));
    expect(four.height, closeTo(waiting.height, 6));
    expect(find.bySemanticsLabel(RegExp('^الكهف، الآية ١٠')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a page that cannot be read takes no room', (tester) async {
    final broken = AyahLinesStore(
      loadBounds: (_) async => throw StateError('broken'),
    );
    await pumpLines(tester, MushafLines(surah: 18, ayah: 10, store: broken));
    await settle(tester);

    expect(tester.getSize(find.byType(MushafLines)).height, 0);
    expect(tester.takeException(), isNull);
  });
}
