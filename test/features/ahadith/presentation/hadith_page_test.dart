import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_bookmark.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_page_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_dock.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_lines.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/step_button.dart';

import '../hadith_fixture.dart';
import 'hadith_harness.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/text_size_panel.dart';

void main() {
  setUpAll(loadAppFonts);

  const share = MethodChannel('dev.fluttercommunity.plus/share');
  const tenth = HadithArgs(bookSlug: 'sahih-bukhari', number: '10');

  Future<HadithHarness> open(
    WidgetTester tester, {
    HadithArgs args = tenth,
    String locale = 'ar',
    double textScale = 1,
    Size size = phone,
    bool grades = false,
    bool settle = true,
    double player = 0,
    void Function(HadithHarness h)? given,
  }) async {
    final h = HadithHarness();
    given?.call(h);
    await h.open(
      tester,
      AppRouter.hadithPath,
      extra: args,
      locale: locale,
      textScale: textScale,
      size: size,
      grades: grades,
      settle: settle,
      player: player,
    );
    return h;
  }

  String longText(int words) => List.filled(words, 'كلمة').join(' ');

  double lineOf(WidgetTester tester) {
    final text = tester.widget<RichText>(
      find
          .byWidgetPredicate(
            (it) => it is RichText && it.text.toPlainText().contains('كلمة'),
          )
          .first,
    );
    final style = text.text.style!;
    return text.textScaler.scale(style.fontSize!) * style.height!;
  }

  testWidgets('the hadith stands in its place in the kitab', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(find.text('كتاب الإيمان'), findsOneWidget);
    expect(find.text('صحيح البخاري، ٣ من ٥١'), findsOneWidget);
    expect(find.text('الحديث ١٠'), findsOneWidget);
    expect(find.text('نص 10'), findsOneWidget);
    expect(
      find.bySemanticsLabel('الحديث ٣ من ٥١ في كتاب الإيمان'),
      findsOneWidget,
    );
    for (final number in ['٨', '٢٠', '٣٠', '٤٠', '٥٠', '٥٨']) {
      expect(find.text(number), findsOneWidget);
    }
    semantics.dispose();
  });

  testWidgets('next and previous go on and back', (tester) async {
    final semantics = tester.ensureSemantics();
    final h = await open(tester);
    await tester.tap(find.bySemanticsLabel('التالي، الحديث ١١'));
    await tester.pumpAndSettle();
    expect(find.text('نص 11'), findsOneWidget);
    expect(find.text('صحيح البخاري، ٤ من ٥١'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('السابق، الحديث ١٠'));
    await tester.pumpAndSettle();
    expect(find.text('نص 10'), findsOneWidget);
    expect(h.places.state.byBook, isEmpty);
    semantics.dispose();
  });

  testWidgets('a swipe follows the reading direction', (tester) async {
    await open(tester);
    await tester.fling(find.byType(HadithLines), const Offset(200, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('نص 11'), findsOneWidget);
    await tester.fling(find.byType(HadithLines), const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('نص 10'), findsOneWidget);
  });

  testWidgets('a swipe to the left is next in English', (tester) async {
    await open(tester, locale: 'en');
    await tester.fling(find.byType(HadithLines), const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('نص 11'), findsOneWidget);
  });

  testWidgets('the button names the kitab it crosses to', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(
      tester,
      args: const HadithArgs(bookSlug: 'sahih-bukhari', number: '58'),
    );
    expect(
      find.bySemanticsLabel('التالي: كتاب العلم، الحديث ٥٩'),
      findsOneWidget,
    );
    expect(find.text('التالي: كتاب العلم'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the step back to the introduction names it', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(
      tester,
      args: const HadithArgs(bookSlug: 'sahih-muslim', number: '1'),
      given: (h) => h.source.failure = const NetworkFailure('بلا نت'),
    );
    await tester.tap(find.bySemanticsLabel('السابق، المقدمة'));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تحميل المقدمة'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('the first and last hadith have one way only', (tester) async {
    List<bool> off() => [
      for (final step in tester.widgetList<StepButton>(find.byType(StepButton)))
        step.target == null,
    ];
    final h = await open(
      tester,
      args: const HadithArgs(bookSlug: 'sahih-bukhari', number: '1'),
    );
    expect(off(), [true, false]);
    h.router.push(
      AppRouter.hadithPath,
      extra: HadithArgs(
        bookSlug: 'sahih-bukhari',
        number: bukhari.entries.last.number,
      ),
    );
    await tester.pumpAndSettle();
    expect(off(), [false, true]);
  });

  testWidgets('the old text stays while the next one loads', (tester) async {
    final h = await open(tester);
    final gate = Completer<void>();
    h.source.gate = gate.future;
    await tester.tap(find.text('الحديث ١١'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('نص 10'), findsOneWidget);
    expect(
      tester
          .widgetList<StepButton>(find.byType(StepButton))
          .map((step) => step.loading),
      [false, true],
    );
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('نص 11'), findsOneWidget);
  });

  testWidgets('a next one that fails says why and can be retried', (
    tester,
  ) async {
    final h = await open(tester);
    h.source.failure = const NetworkFailure('لا يوجد اتصال بالإنترنت.');
    await tester.tap(find.text('الحديث ١١'));
    await tester.pumpAndSettle();
    expect(find.text('نص 10'), findsOneWidget);
    expect(find.text('تعذّر تحميل الحديث ١١'), findsOneWidget);
    expect(find.text('لا يوجد اتصال بالإنترنت.'), findsOneWidget);
    h.source.failure = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('نص 11'), findsOneWidget);
    expect(find.text('تعذّر تحميل الحديث ١١'), findsNothing);
  });

  testWidgets('a text not on the phone says so offline', (tester) async {
    final h = await open(
      tester,
      given: (h) => h.source.failure = const NetworkFailure('لا اتصال'),
    );
    expect(find.text('نص هذا الحديث غير متاح الآن'), findsOneWidget);
    expect(find.text('لا اتصال'), findsOneWidget);
    h.source.failure = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('نص 10'), findsOneWidget);
  });

  testWidgets('a text the source does not have says so and ends', (
    tester,
  ) async {
    await open(tester, given: (h) => h.source.absent.add('10'), settle: false);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('نص هذا الحديث غير متوفر في المصدر'), findsOneWidget);
    expect(find.byType(HadithTextSkeleton), findsNothing);
  });

  testWidgets('grouped numbers head the page together', (tester) async {
    await open(
      tester,
      args: const HadithArgs(bookSlug: 'sahih-bukhari', number: '300'),
    );
    expect(find.text('الأحاديث ٢٩٩، ٣٠٠، ٣٠١'), findsWidgets);
  });

  group('the translation', () {
    testWidgets('opens in its own space, left to right, and closes', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('الترجمة'));
      await tester.pumpAndSettle();
      expect(find.text('الترجمة الإنجليزية'), findsOneWidget);
      final english = find.textContaining('words', findRichText: true);
      expect(tester.widget<RichText>(english).textDirection, TextDirection.ltr);
      expect(find.text('نص 10'), findsOneWidget);
      expect(find.text('نسخ'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('الترجمة الإنجليزية'), findsNothing);
      expect(find.text('نسخ'), findsOneWidget);
    });

    testWidgets('that closed by itself does not hold the way back', (
      tester,
    ) async {
      final h = await open(
        tester,
        given: (h) => h.source.texts['11'] = textOf('11', english: ''),
      );
      h.router.push(AppRouter.hadithPath, extra: tenth);
      await tester.pumpAndSettle();
      await tester.tap(find.text('الترجمة'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(StepButton).last);
      await tester.pumpAndSettle();
      expect(find.text('الترجمة الإنجليزية'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('نص 11'), findsNothing);
      expect(find.text('نص 10'), findsOneWidget);
    });

    testWidgets('takes at most 45% of the height', (tester) async {
      await open(
        tester,
        given: (h) => h.source.texts['10'] = textOf(
          '10',
          arabic: longText(200),
          english: List.filled(600, 'word').join(' '),
        ),
      );
      await tester.tap(find.text('الترجمة'));
      await tester.pumpAndSettle();
      final top = tester.getTopLeft(find.text('الترجمة الإنجليزية')).dy;
      final dock = tester.getTopLeft(find.byType(StepButton).first).dy;
      expect(dock - top, lessThanOrEqualTo(800 * .45));
    });

    testWidgets('that does not exist says so', (tester) async {
      final semantics = tester.ensureSemantics();
      await open(
        tester,
        given: (h) => h.source.texts['10'] = textOf('10', english: ''),
      );
      await tester.tap(find.bySemanticsLabel('لا ترجمة لهذا الحديث'));
      await tester.pumpAndSettle();
      expect(find.text('لا ترجمة لهذا الحديث'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('the heart', () {
    const bookmark = HadithBookmark(
      bookSlug: 'sahih-bukhari',
      hadithNumber: '10',
    );

    testWidgets('fills with the word, and empties again', (tester) async {
      final h = await open(tester);
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(find.text('محفوظ'), findsOneWidget);
      expect(h.bookmarks.state.texts[bookmark]!.arabicHadith, 'نص 10');
      await tester.tap(find.text('محفوظ'));
      await tester.pumpAndSettle();
      expect(find.text('حفظ'), findsOneWidget);
    });

    testWidgets('goes back when saving fails', (tester) async {
      final h = await open(tester);
      h.source.failure = const CacheFailure('');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(find.text('حفظ'), findsOneWidget);
      expect(find.text('تعذّر حفظ الحديث'), findsOneWidget);
    });
  });

  group('taking the text out', () {
    late List<MethodCall> calls;

    void listen(WidgetTester tester, {bool shares = true}) {
      calls = [];
      tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method.startsWith('Clipboard')) calls.add(call);
          return null;
        })
        ..setMockMethodCallHandler(share, (call) async {
          if (!shares) throw PlatformException(code: 'none');
          calls.add(call);
          return 'done';
        });
      addTearDown(() {
        tester.binding.defaultBinaryMessenger
          ..setMockMethodCallHandler(SystemChannels.platform, null)
          ..setMockMethodCallHandler(share, null);
      });
    }

    const words = 'نص 10\n\nصحيح البخاري، كتاب الإيمان، الحديث ١٠';

    testWidgets('copies the text with its place', (tester) async {
      listen(tester);
      await open(tester);
      await tester.tap(find.text('نسخ'));
      await tester.pumpAndSettle();
      expect((calls.single.arguments as Map)['text'], words);
      expect(find.text('نُسخ نص الحديث'), findsOneWidget);
    });

    testWidgets('shares the same words, without the grade', (tester) async {
      listen(tester);
      await open(tester);
      await tester.tap(find.text('مشاركة'));
      await tester.pumpAndSettle();
      expect((calls.single.arguments as Map)['text'], words);
    });

    testWidgets('shares the grade only when grades are shown', (tester) async {
      listen(tester);
      await open(tester, grades: true);
      expect(find.byType(AppTag), findsOneWidget);
      await tester.tap(find.text('مشاركة'));
      await tester.pumpAndSettle();
      expect((calls.single.arguments as Map)['text'], '$words، صحيح');
    });

    testWidgets('says when the share window does not open', (tester) async {
      listen(tester, shares: false);
      await open(tester);
      await tester.tap(find.text('مشاركة'));
      await tester.pumpAndSettle();
      expect(find.text('تعذّر فتح نافذة المشاركة'), findsOneWidget);
    });
  });

  testWidgets('no grade shows while grades are hidden', (tester) async {
    await open(tester);
    expect(find.byType(AppTag), findsNothing);
  });

  testWidgets('next follows the filter when grades are shown', (tester) async {
    await open(
      tester,
      grades: true,
      args: const HadithArgs(
        bookSlug: 'ibn-e-majah',
        number: '1437',
        grade: HadithStatus.daeef,
      ),
    );
    await tester.tap(find.byType(StepButton).last);
    await tester.pumpAndSettle();
    expect(find.text('نص 1438'), findsOneWidget);
  });

  testWidgets('reading on from the kitab moves the last place', (tester) async {
    final h = await open(
      tester,
      args: const HadithArgs(
        bookSlug: 'sahih-bukhari',
        number: '58',
        reading: true,
      ),
    );
    await tester.tap(find.byType(StepButton).last);
    await tester.pumpAndSettle();
    final place = h.places.state.byBook['sahih-bukhari']!;
    expect((place.kitabId, place.number), (3, '59'));
  });

  group('a long text', () {
    Finder view() => find.descendant(
      of: find.byType(HadithLines),
      matching: find.byType(ListView),
    );

    double line(WidgetTester tester) =>
        tester.widget<ListView>(view()).itemExtent!;

    List<String> shown(WidgetTester tester) => [
      for (final element
          in find
              .descendant(of: view(), matching: find.byType(Opacity))
              .evaluate())
        if ((element.widget as Opacity).opacity > 0)
          tester
              .widget<Text>(
                find.descendant(
                  of: find.byElementPredicate((e) => e == element),
                  matching: find.byType(Text),
                ),
              )
              .data!,
    ];

    Future<HadithHarness> openLong(WidgetTester tester) => open(
      tester,
      given: (h) => h.source.texts['10'] = textOf(
        '10',
        arabic: List.generate(400, (i) => 'كلمة$i').join(' '),
      ),
    );

    testWidgets('shows whole lines only and rests on one', (tester) async {
      await openLong(tester);
      final first = shown(tester);
      expect(
        first.length * line(tester),
        lessThanOrEqualTo(tester.getSize(view()).height),
      );
      await tester.fling(view(), const Offset(0, -157), 700);
      await tester.pumpAndSettle();
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: view(), matching: find.byType(Scrollable)),
          )
          .position;
      final passed = position.pixels / line(tester);
      expect(passed, greaterThan(0));
      expect(passed, closeTo(passed.roundToDouble(), .01));
      expect(shown(tester), hasLength(first.length));
    });

    testWidgets('rests on whole lines after the size changed', (tester) async {
      final h = await openLong(tester);
      ScrollPosition position() => tester
          .state<ScrollableState>(
            find.descendant(of: view(), matching: find.byType(Scrollable)),
          )
          .position;
      await tester.drag(view(), const Offset(0, -450));
      await tester.pumpAndSettle();
      for (final size in [HadithTextSize.large, HadithTextSize.smallest]) {
        h.size.choose(size);
        await tester.pumpAndSettle();
        final passed = position().pixels / line(tester);
        expect(passed, greaterThan(1));
        expect(passed, closeTo(passed.roundToDouble(), .01));
        final whole = (tester.getSize(view()).height / line(tester)).floor();
        expect(shown(tester).length, greaterThanOrEqualTo(whole - 1));
      }
      await tester.fling(view(), const Offset(0, -900), 4000);
      await tester.pumpAndSettle();
      await tester.fling(view(), const Offset(0, -900), 4000);
      await tester.pumpAndSettle();
      expect(position().pixels, closeTo(position().maxScrollExtent, .01));
    });

    testWidgets('opens the next one at its top', (tester) async {
      await openLong(tester);
      await tester.drag(view(), const Offset(0, -300));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(StepButton).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(StepButton).first);
      await tester.pumpAndSettle();
      expect(shown(tester).first, startsWith('كلمة0 '));
    });

    testWidgets('is one text for a screen reader', (tester) async {
      final h = HadithHarness();
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await h.open(tester, AppRouter.hadithPath, extra: tenth);
      expect(find.byType(HadithText), findsOneWidget);
    });

    testWidgets('is painted as wide as it was measured', (tester) async {
      await open(
        tester,
        given: (h) => h.source.texts['10'] = textOf(
          '10',
          arabic: List.filled(120, 'لا كلمة إلا الأولى').join(' '),
        ),
      );
      final texts = find.descendant(of: view(), matching: find.byType(Text));
      expect(texts, findsWidgets);
      for (final element in texts.evaluate().toList()) {
        final line = element.widget as Text;
        final measured = TextPainter(
          text: TextSpan(text: line.data, style: line.style),
          textDirection: TextDirection.rtl,
          textScaler: line.textScaler!,
          locale: const Locale('ar'),
        )..layout();
        final painted = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byElementPredicate((e) => e == element),
            matching: find.byType(RichText),
          ),
        );
        expect(
          painted.getMaxIntrinsicWidth(double.infinity),
          closeTo(measured.width, .5),
        );
        measured.dispose();
      }
    });

    test('is split into lines without losing a letter', () {
      const style = TextStyle(fontSize: 20);
      final text = 'أولى ${longText(120)}\nثانية ${longText(40)}';
      final lines = linesOf(
        text,
        style: style,
        scaler: TextScaler.noScaling,
        width: 200,
      );
      expect(lines.length, greaterThan(5));
      expect(
        lines.join().replaceAll(' ', ''),
        text.replaceAll(RegExp(r'\s'), ''),
      );
    });
  });

  testWidgets('at 1.7 the next button stands over the previous one', (
    tester,
  ) async {
    await open(tester, textScale: 1.7);
    final steps = tester
        .widgetList<StepButton>(find.byType(StepButton))
        .map((step) => step.isNext);
    expect(steps, [true, false]);
    expect(
      tester.getTopLeft(find.byType(StepButton).first).dy,
      lessThan(tester.getTopLeft(find.byType(StepButton).last).dy),
    );
  });

  testWidgets('in tight room a swipe shows that the next one is loading', (
    tester,
  ) async {
    final h = await open(
      tester,
      textScale: 2,
      size: const Size(360, 740),
      given: (h) => h.source.texts['10'] = textOf('10', arabic: longText(150)),
    );
    final gate = Completer<void>();
    h.source.gate = gate.future;
    await tester.flingFrom(const Offset(180, 360), const Offset(200, 0), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester
          .widgetList<AppButton>(find.byType(AppButton).hitTestable())
          .where((button) => button.loading),
      hasLength(1),
    );
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('الحديث ١١'), findsWidgets);
  });

  for (final scale in [1.7, 2.0]) {
    testWidgets('the place in the kitab is whole in English at $scale', (
      tester,
    ) async {
      await open(
        tester,
        locale: 'en',
        textScale: scale,
        size: const Size(360, 740),
      );
      expect(find.text('3 of 51'), findsOneWidget);
    });
  }

  testWidgets('the longest kitab name leaves room for the hadith at 2.0', (
    tester,
  ) async {
    int length(Kitab kitab) => kitab.chapter.chapterEnglish.length;
    final kitab = bukhari.kutub.reduce((a, b) => length(b) > length(a) ? b : a);
    final number = bukhari.entries
        .firstWhere((entry) => entry.kitabId == kitab.id)
        .number;
    final semantics = tester.ensureSemantics();
    await open(
      tester,
      args: HadithArgs(bookSlug: 'sahih-bukhari', number: number),
      locale: 'en',
      textScale: 2,
      size: const Size(360, 640),
      given: (h) => h.source.texts[number] = textOf(
        number,
        arabic: longText(150),
        english: List.filled(200, 'word').join(' '),
      ),
    );
    await expectUsable(tester);
    expect(
      find.bySemanticsLabel(
        RegExp(RegExp.escape(kitab.chapter.chapterEnglish)),
      ),
      findsWidgets,
    );
    await tester.tap(find.text('Translation'));
    await tester.pumpAndSettle();
    await expectUsable(tester);
    expect(find.byType(HadithDock), findsNothing);
    await tester.tap(find.byTooltip('Hide the translation'));
    await tester.pumpAndSettle();
    expect(find.byType(StepButton), findsNWidgets(2));
    semantics.dispose();
  });

  for (final (locale, translate, hide) in [
    ('ar', 'الترجمة', 'إخفاء الترجمة'),
    ('en', 'Translation', 'Hide the translation'),
  ]) {
    for (final (scale, size) in [
      (2.0, const Size(360, 740)),
      (2.0, const Size(360, 640)),
      (1.5, const Size(360, 740)),
      (1.5, const Size(360, 800)),
      (1.3, const Size(360, 740)),
      (1.3, const Size(360, 640)),
    ]) {
      testWidgets('the translation at $scale leaves two lines of the hadith, '
          '$locale on $size', (tester) async {
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
        addTearDown(tester.view.reset);
        await open(
          tester,
          args: const HadithArgs(bookSlug: 'sahih-bukhari', number: '8'),
          locale: locale,
          textScale: scale,
          size: size,
          given: (h) => h.source.texts['8'] = textOf(
            '8',
            arabic: longText(150),
            english: List.filled(200, 'word').join(' '),
          ),
        );
        expect(tester.takeException(), isNull);
        double room(double bottom) =>
            bottom - tester.getRect(find.byType(TopBar)).bottom;
        final line = lineOf(tester);
        expect(
          room(tester.getRect(find.byType(HadithDock)).top),
          greaterThanOrEqualTo(2 * line),
        );
        await tester.tap(find.text(translate));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          room(tester.getRect(find.byType(LowerPanel)).top),
          greaterThanOrEqualTo(2 * line),
        );
        await tester.tap(find.byTooltip(hide));
        await tester.pumpAndSettle();
        expect(find.byType(HadithDock), findsOneWidget);
      });
    }
  }

  for (final (locale, book) in [
    ('ar', 'صحيح البخاري'),
    ('en', 'Sahih al-Bukhari'),
  ]) {
    for (final (scale, size) in [
      (1.5, const Size(360, 740)),
      (1.5, const Size(360, 800)),
      (2.0, const Size(360, 640)),
    ]) {
      testWidgets('the book is named at $scale, $locale on $size', (
        tester,
      ) async {
        await open(tester, locale: locale, textScale: scale, size: size);
        expect(find.text(book), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final size in [
    const Size(360, 640),
    const Size(360, 800),
    const Size(390, 844),
  ]) {
    testWidgets('the translation keeps the place in a long hadith, $size', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
      addTearDown(tester.view.reset);
      await open(
        tester,
        size: size,
        given: (h) => h.source.texts['10'] = textOf(
          '10',
          arabic: longText(400),
          english: List.filled(200, 'word').join(' '),
        ),
      );
      double read() => tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(HadithLines),
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;
      await tester.drag(find.byType(HadithLines), const Offset(0, -200));
      await tester.pumpAndSettle();
      final before = read();
      expect(before, greaterThan(100));
      await tester.tap(find.text('الترجمة'));
      await tester.pumpAndSettle();
      expect(read(), before);
      await tester.tap(find.byTooltip('إخفاء الترجمة'));
      await tester.pumpAndSettle();
      expect(read(), before);
    });
  }

  for (final (scale, size) in [
    (1.0, phone),
    (2.0, const Size(360, 640)),
    (1.0, const Size(800, 360)),
  ]) {
    testWidgets('a failed move leaves back free and can be closed, $scale on '
        '$size', (tester) async {
      final h = await open(
        tester,
        args: const HadithArgs(bookSlug: 'sahih-bukhari', number: '8'),
        textScale: scale,
        size: size,
        given: (h) => h.source.texts['10'] = textOf(
          '10',
          english: List.filled(200, 'word').join(' '),
        ),
      );
      h.router.push(AppRouter.hadithPath, extra: tenth);
      await tester.pumpAndSettle();
      await tester.tap(find.text('الترجمة'));
      await tester.pumpAndSettle();
      h.source.failure = const NetworkFailure('بلا نت');
      Future<void> next() async {
        await tester.flingFrom(
          Offset(
            size.width / 2,
            tester.getRect(find.byType(TopBar).last).bottom + 20,
          ),
          const Offset(150, 0),
          1000,
        );
        await tester.pumpAndSettle();
      }

      await next();
      expect(find.text('بلا نت'), findsOneWidget);
      await tester.tap(find.byTooltip('إغلاق'));
      await tester.pumpAndSettle();
      expect(find.text('بلا نت'), findsNothing);
      await next();
      expect(find.text('بلا نت'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('نص 10'), findsNothing);
      expect(find.text('نص 8'), findsOneWidget);
    });
  }

  testWidgets('a failed move is announced with its cause', (tester) async {
    final semantics = tester.ensureSemantics();
    final h = await open(tester);
    h.source.failure = const NetworkFailure('بلا نت');
    await tester.tap(find.byType(StepButton).last);
    await tester.pumpAndSettle();
    expect(
      find.semantics.byPredicate(
        (node) =>
            node.flagsCollection.isLiveRegion &&
            node.label.contains('تعذّر تحميل الحديث ١١') &&
            node.label.contains('بلا نت'),
      ),
      findsOne,
    );
    expect(find.bySemanticsLabel('إعادة المحاولة'), findsOneWidget);
    expect(find.byTooltip('إغلاق'), findsOneWidget);
    semantics.dispose();
  });

  for (final (locale, player) in [
    ('ar', 0.0),
    ('en', 0.0),
    ('ar', 88.0),
    ('en', 88.0),
  ]) {
    testWidgets('on its side a line of the hadith stays over the translation, '
        '$locale, over a player of $player', (tester) async {
      final padding = FakeViewPadding(top: 24, bottom: player == 0 ? 24 : 0);
      tester.view.padding = padding;
      tester.view.viewPadding = padding;
      addTearDown(tester.view.reset);
      await open(
        tester,
        locale: locale,
        size: const Size(800, 360),
        player: player,
        given: (h) => h.source.texts['10'] = textOf(
          '10',
          arabic: longText(150),
          english: List.filled(200, 'word').join(' '),
        ),
      );
      await tester.tap(find.text(locale == 'ar' ? 'الترجمة' : 'Translation'));
      await tester.pumpAndSettle();
      final text = tester.getRect(find.byType(HadithText));
      expect(
        tester.getRect(find.byType(LowerPanel)).top - text.top,
        greaterThanOrEqualTo(lineOf(tester)),
      );
    });
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets('a long hadith keeps its place, at $scale', (tester) async {
      const upright = Size(360, 800);
      const onItsSide = Size(800, 360);
      final h = await open(
        tester,
        size: upright,
        textScale: scale,
        given: (h) => h.source.texts
          ..['10'] = textOf('10', arabic: longText(400))
          ..['11'] = textOf('11', arabic: longText(400)),
      );
      ScrollPosition position() => tester
          .stateList<ScrollableState>(find.byType(Scrollable))
          .firstWhere((it) => it.axisDirection == AxisDirection.down)
          .position;
      double tall() =>
          position().maxScrollExtent + position().viewportDimension;
      double top() => position().pixels / tall();
      Future<void> turnTo(Size size) async {
        tester.view.physicalSize = size * tester.view.devicePixelRatio;
        await tester.pumpAndSettle();
      }

      position().jumpTo(tall() * .5);
      await tester.pumpAndSettle();
      final before = top();
      expect(before, closeTo(.5, .02));
      await turnTo(onItsSide);
      expect(top(), closeTo(before, .06));
      await turnTo(upright);
      expect(top(), closeTo(before, .06));
      for (final size in HadithTextSize.values.reversed) {
        h.size.choose(size);
        await tester.pumpAndSettle();
        expect(top(), closeTo(before, .06));
      }
      h.size.choose(HadithTextSize.medium);
      await tester.pumpAndSettle();

      final cubit = tester
          .element(find.byType(HadithDock).first)
          .read<HadithPageCubit>();
      await cubit.goNext();
      await tester.pumpAndSettle();
      expect(top(), 0);
      await cubit.goPrevious();
      await tester.pumpAndSettle();
      expect(top(), 0);
      await turnTo(onItsSide);
      expect(top(), 0);
    });
  }

  testWidgets('a short hadith on its side scrolls each time the translation '
      'opens', (tester) async {
    await open(
      tester,
      size: const Size(800, 412),
      given: (h) => h.source.texts['10'] = textOf(
        '10',
        arabic: longText(22),
        english: List.filled(200, 'word').join(' '),
      ),
    );
    ScrollPosition position() => tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .firstWhere((it) => it.axisDirection == AxisDirection.down)
        .position;
    for (var time = 0; time < 2; time++) {
      expect(position().maxScrollExtent, 0);
      await tester.tap(find.text('الترجمة'));
      await tester.pumpAndSettle();
      expect(position().maxScrollExtent, greaterThan(30));
      await tester.drag(find.byType(HadithText), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(position().pixels, 0);
      await tester.drag(find.byType(HadithText), const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(position().pixels, greaterThan(20));
      await tester.tap(find.byTooltip('إخفاء الترجمة'));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a text that arrives after a retry opens at its top', (
    tester,
  ) async {
    final h = await open(
      tester,
      size: const Size(360, 640),
      textScale: 2,
      given: (h) => h.source.failure = const NetworkFailure('بلا نت'),
    );
    ScrollPosition position() => tester
        .stateList<ScrollableState>(find.byType(Scrollable))
        .firstWhere((it) => it.axisDirection == AxisDirection.down)
        .position;
    position().jumpTo(position().maxScrollExtent);
    await tester.pumpAndSettle();
    h.source
      ..failure = null
      ..texts['10'] = textOf('10', arabic: longText(150));
    await tester
        .element(find.byType(HadithDock).first)
        .read<HadithPageCubit>()
        .load();
    await tester.pumpAndSettle();
    expect(position().pixels, 0);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('on its side over the player the text size leaves the hadith '
        'in sight, at $scale', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);
      await open(
        tester,
        size: const Size(800, 360),
        player: 88,
        textScale: scale,
        given: (h) =>
            h.source.texts['10'] = textOf('10', arabic: longText(150)),
      );
      await tester.tap(find.byTooltip('حجم النص'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(TextSizePanel), findsOneWidget);
      if (scale > 1) return;
      expect(
        tester.getRect(find.byType(LowerPanel)).top -
            tester.getRect(find.byType(HadithText)).top,
        greaterThanOrEqualTo(lineOf(tester)),
      );
    });
  }

  testWidgets('a move closes the text size, and its failure is said', (
    tester,
  ) async {
    final h = await open(tester);
    h.source.failure = const NetworkFailure('بلا نت');
    await tester.tap(find.byTooltip('حجم النص'));
    await tester.pumpAndSettle();
    expect(find.byType(TextSizePanel), findsOneWidget);
    await tester.fling(find.byType(HadithLines), const Offset(200, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.byType(TextSizePanel), findsNothing);
    expect(find.text('بلا نت'), findsOneWidget);
  });

  for (final (locale, translate, retry, close, cause, step) in [
    ('ar', 'الترجمة', 'إعادة المحاولة', 'إغلاق', 'لا اتصال بالإنترنت', 200.0),
    (
      'en',
      'Translation',
      'Try again',
      'Close',
      'Server took too long to respond.',
      -200.0,
    ),
  ]) {
    for (final (scale, size) in [
      (2.0, const Size(360, 740)),
      (2.0, const Size(360, 640)),
      (1.5, const Size(360, 740)),
      (1.5, const Size(740, 360)),
      (1.0, const Size(740, 360)),
      (1.0, const Size(800, 360)),
      (1.3, const Size(360, 740)),
      (1.3, const Size(360, 640)),
      (1.0, const Size(360, 640)),
    ]) {
      testWidgets('a swipe that fails beside the translation says so, '
          '$locale at $scale on $size', (tester) async {
        tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
        tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
        addTearDown(tester.view.reset);
        final h = await open(
          tester,
          args: const HadithArgs(bookSlug: 'sahih-bukhari', number: '1438'),
          locale: locale,
          textScale: scale,
          size: size,
          given: (h) => h.source.texts['1438'] = textOf(
            '1438',
            arabic: longText(150),
            english: List.filled(200, 'word').join(' '),
          ),
        );
        await tester.tap(find.text(translate));
        await tester.pumpAndSettle();
        h.source.failure = NetworkFailure(cause);
        final top = tester.getRect(find.byType(TopBar)).bottom;
        final bottom = tester.getRect(find.byType(LowerPanel)).top;
        await tester.flingFrom(
          Offset(size.width / 2, (top + bottom) / 2),
          Offset(step, 0),
          1000,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text(cause), findsOneWidget);
        expect(find.byType(LowerPanel), findsNothing);
        if (size.height > 500) {
          expect(
            tester.getRect(find.byType(HadithDock)).top -
                tester.getRect(find.byType(TopBar)).bottom,
            greaterThanOrEqualTo(2 * lineOf(tester)),
          );
        }
        if (find.text(translate).evaluate().isEmpty) {
          await tester.tap(find.byTooltip(close));
        } else {
          await tester.tap(find.text(translate));
        }
        await tester.pumpAndSettle();
        expect(find.text(cause), findsNothing);
        expect(find.byType(LowerPanel), findsOneWidget);
        await tester.flingFrom(
          Offset(size.width / 2, (top + bottom) / 2),
          Offset(step, 0),
          1000,
        );
        await tester.pumpAndSettle();
        h.source.failure = null;
        await tester.tap(find.text(retry));
        await tester.pumpAndSettle();
        expect(find.text(cause), findsNothing);
        expect(find.byType(LowerPanel), findsOneWidget);
      });
    }
  }

  for (final locale in ['ar', 'en']) {
    for (final (scale, size) in [
      (1.0, phone),
      (2.0, phone),
      (1.0, const Size(800, 360)),
      (1.0, const Size(320, 568)),
    ]) {
      testWidgets('it can be used in $locale at $scale on $size', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await open(
          tester,
          locale: locale,
          textScale: scale,
          size: size,
          given: (h) => h.source.texts['10'] = textOf(
            '10',
            arabic: longText(150),
            english: List.filled(200, 'word').join(' '),
          ),
        );
        await expectUsable(tester);
        await tester.tap(find.text(locale == 'ar' ? 'الترجمة' : 'Translation'));
        await tester.pumpAndSettle();
        await expectUsable(tester);
        await tester.tap(
          find.byTooltip(locale == 'ar' ? 'حجم النص' : 'Text size'),
        );
        await tester.pumpAndSettle();
        await expectUsable(tester);
        semantics.dispose();
      });
    }
  }
}
