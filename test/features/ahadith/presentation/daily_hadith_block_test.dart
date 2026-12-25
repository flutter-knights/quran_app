import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/daily_hadith_block.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';

import '../hadith_fixture.dart';
import 'hadith_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<HadithHarness> open(
    WidgetTester tester, {
    String locale = 'ar',
    double textScale = 1,
    bool settle = true,
    void Function(HadithHarness h)? given,
  }) async {
    final h = HadithHarness();
    given?.call(h);
    await h.open(
      tester,
      AppRouter.homePath,
      locale: locale,
      textScale: textScale,
      settle: settle,
    );
    return h;
  }

  testWidgets('it shows the words and their source, and opens', (tester) async {
    final h = await open(tester);
    expect(find.text('حديث اليوم'), findsOneWidget);
    expect(find.text('نص 10'), findsOneWidget);
    expect(find.text('صحيح البخاري ١٠، كتاب الإيمان'), findsOneWidget);
    await tester.tap(find.text('نص 10'));
    await tester.pumpAndSettle();
    final args = h.pushed.last.extra! as HadithArgs;
    expect((args.bookSlug, args.number), ('sahih-bukhari', '10'));
    expect(args.reading, isFalse);
  });

  testWidgets('a long text is cut at a word end', (tester) async {
    final words = List.generate(200, (i) => 'كلمة$i');
    await open(
      tester,
      given: (h) =>
          h.source.texts['10'] = textOf('10', arabic: words.join(' ')),
    );
    final shown = tester
        .widget<Text>(
          find.descendant(
            of: find.byType(HadithExcerpt),
            matching: find.byType(Text),
          ),
        )
        .data!;
    expect(shown, endsWith('…'));
    final kept = shown.substring(0, shown.length - 1).split(' ');
    expect(kept, words.take(kept.length));
    expect(kept.length, greaterThan(8));
  });

  testWidgets('two lines hold its place while it loads', (tester) async {
    final gate = Completer<void>();
    await open(
      tester,
      settle: false,
      given: (h) => h.source.gate = gate.future,
    );
    expect(find.text('حديث اليوم'), findsOneWidget);
    expect(
      tester.widget<HadithTextSkeleton>(find.byType(HadithTextSkeleton)).lines,
      2,
    );
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('نص 10'), findsOneWidget);
  });

  testWidgets('it takes no height when there is none today', (tester) async {
    await open(
      tester,
      given: (h) => h.source.failure = const NetworkFailure(''),
    );
    expect(find.text('حديث اليوم'), findsNothing);
    expect(
      tester
          .getSize(
            find.descendant(
              of: find.byType(DailyHadithBlock),
              matching: find.byType(SizedBox),
            ),
          )
          .height,
      0,
    );
  });

  testWidgets('a new day brings its own when the app is back', (tester) async {
    final h = await open(tester);
    h.source.today = '11';
    resumeApp(tester);
    await tester.pumpAndSettle();
    expect(find.text('نص 10'), findsOneWidget);
    expect(h.source.days, hasLength(1));
    h.now = DateTime(2026, 5, 30, 0, 5);
    resumeApp(tester);
    await tester.pumpAndSettle();
    expect(find.text('نص 11'), findsOneWidget);
  });

  testWidgets('a new day brings its own while the app stays open', (
    tester,
  ) async {
    final h = await open(tester);
    h.source.today = '11';
    h.now = DateTime(2026, 5, 29, 23, 59, 59);
    await tester.pump(const Duration(hours: 1, minutes: 59));
    await tester.pumpAndSettle();
    expect(find.text('نص 10'), findsOneWidget);
    h.now = DateTime(2026, 5, 30);
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('نص 11'), findsOneWidget);
    h.source.today = '12';
    h.now = DateTime(2026, 5, 31);
    await tester.pump(const Duration(days: 1));
    await tester.pumpAndSettle();
    expect(find.text('نص 12'), findsOneWidget);
  });

  testWidgets('nothing is asked for at midnight while the app is away', (
    tester,
  ) async {
    final h = await open(tester);
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    h.now = DateTime(2026, 5, 30, 0, 5);
    await tester.pump(const Duration(hours: 3));
    expect(h.source.days, hasLength(1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    resumeApp(tester);
    await tester.pumpAndSettle();
    expect(h.source.days, hasLength(2));
  });

  testWidgets('one that could not be loaded comes when the app is back', (
    tester,
  ) async {
    final h = await open(
      tester,
      given: (h) => h.source.failure = const NetworkFailure(''),
    );
    h.source.failure = null;
    resumeApp(tester);
    await tester.pumpAndSettle();
    expect(find.text('نص 10'), findsOneWidget);
  });

  for (final locale in ['ar', 'en']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('it can be used in $locale at $scale', (tester) async {
        final semantics = tester.ensureSemantics();
        await open(tester, locale: locale, textScale: scale);
        await expectUsable(tester);
        semantics.dispose();
      });
    }
  }
}
