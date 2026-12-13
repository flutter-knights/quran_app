import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/running_head.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_paper_colors.dart';

Widget _host({
  String surahName = 'آل عمران',
  int juz = 3,
  double scale = 1,
  VoidCallback? onBack,
  VoidCallback? onOpenMenu,
  VoidCallback? onSearch,
  VoidCallback? onPlaces,
}) => MaterialApp(
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  supportedLocales: const [Locale('ar'), Locale('en')],
  locale: const Locale('ar'),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: Scaffold(
    body: Column(
      children: [
        SizedBox(
          width: 360,
          child: RunningHead(
            surahName: surahName,
            juz: juz,
            colors: MushafPaper.cream.colors,
            onBack: onBack ?? () {},
            onOpenMenu: onOpenMenu ?? () {},
            onSearch: onSearch ?? () {},
            onSavePage: onPlaces ?? () {},
          ),
        ),
      ],
    ),
  ),
);

void main() {
  testWidgets('prints the surah and the juz', (tester) async {
    await tester.pumpWidget(_host());
    expect(find.text('آل عمران'), findsOneWidget);
    expect(find.text('الجزء ٣'), findsOneWidget);
  });

  testWidgets('search and the bookmark call their handlers', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(
      _host(
        onSearch: () => taps.add('search'),
        onPlaces: () => taps.add('places'),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('head-search')));
    await tester.tap(find.byKey(const ValueKey('head-places')));
    expect(taps, ['search', 'places']);
  });

  testWidgets('a page still loading shows a placeholder for the surah', (
    tester,
  ) async {
    await tester.pumpWidget(_host(surahName: ''));
    expect(find.byKey(const ValueKey('head-surah-loading')), findsOneWidget);
    await tester.pumpWidget(_host());
    expect(find.byKey(const ValueKey('head-surah-loading')), findsNothing);
  });

  testWidgets('back calls onBack', (tester) async {
    var backs = 0;
    await tester.pumpWidget(_host(onBack: () => backs++));
    await tester.tap(find.byKey(const ValueKey('head-back')));
    expect(backs, 1);
  });

  testWidgets('the surah and the juz each open the menu', (tester) async {
    var opens = 0;
    await tester.pumpWidget(_host(onOpenMenu: () => opens++));
    await tester.tap(find.byKey(const ValueKey('head-surah')));
    await tester.tap(find.byKey(const ValueKey('head-juz')));
    expect(opens, 2);
  });

  testWidgets('the surah and the juz paint their ink on the paper surface', (
    tester,
  ) async {
    await tester.pumpWidget(_host());
    for (final key in ['head-surah', 'head-juz']) {
      final material = tester.widget<Material>(
        find
            .ancestor(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, MushafPaper.cream.colors.background);
    }
  });

  for (final scale in [1.0, 2.0]) {
    for (final key in ['head-surah', 'head-juz']) {
      testWidgets('$key is a 48 px tap target at ${scale}x text', (
        tester,
      ) async {
        await tester.pumpWidget(_host(scale: scale));
        expect(
          tester.getSize(find.byKey(ValueKey(key))).height,
          greaterThanOrEqualTo(48),
        );
      });
    }
  }

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('is 48 px tall at ${scale}x text', (tester) async {
      await tester.pumpWidget(_host(scale: scale));
      expect(tester.getSize(find.byType(RunningHead)).height, 48);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('long labels stay on one line at 2x text', (tester) async {
    await tester.pumpWidget(_host(surahName: 'الأحزاب', juz: 30, scale: 2));
    expect(tester.takeException(), isNull);
    for (final key in ['head-surah', 'head-juz']) {
      final text = tester.widget<Text>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(Text),
        ),
      );
      expect(text.maxLines, 1);
    }
  });
}
