import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_bookmark.dart';
import 'package:quran_app/features/ahadith/domain/entities/saved_hadith.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';

import '../hadith_fixture.dart';
import 'hadith_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  SavedHadith saved(String slug, String number, {String? text}) => SavedHadith(
    bookmark: HadithBookmark(bookSlug: slug, hadithNumber: number),
    hadith: text == null ? null : textOf(number, arabic: text),
  );

  Future<HadithHarness> open(
    WidgetTester tester, {
    String locale = 'ar',
    double textScale = 1,
    bool settle = true,
    void Function(HadithHarness h)? given,
  }) async {
    final h = HadithHarness();
    h.source.saved = [
      saved('ibn-e-majah', '1437', text: 'قال «كلمة ابن ماجه»'),
      saved('sahih-bukhari', '1', text: 'قال «أولى ثانية» ثم'),
      saved('sahih-bukhari', '8', text: 'نص بلا كلام منقول'),
      saved('sahih-bukhari', '9', text: 'قال " ثالثة رابعة " .'),
    ];
    given?.call(h);
    await h.open(
      tester,
      AppRouter.savedHadithPath,
      locale: locale,
      textScale: textScale,
      settle: settle,
    );
    return h;
  }

  Future<void> remove(WidgetTester tester, String number) async {
    await tester.tap(
      find.byTooltip('إزالة الحديث $number من الأحاديث المحفوظة'),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('saved hadith stand by book, led by their words', (tester) async {
    await open(tester);
    expect(find.text('٤ أحاديث'), findsOneWidget);
    expect(find.text('كتاب بدء الوحي، الحديث ١'), findsOneWidget);
    expect(find.text('«أولى ثانية»'), findsOneWidget);
    expect(find.text('«ثالثة رابعة»'), findsOneWidget);
    expect(find.text('نص بلا كلام منقول'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('صحيح البخاري')).dy,
      lessThan(tester.getTopLeft(find.text('سنن ابن ماجه')).dy),
    );
  });

  testWidgets('a long text without quoted words is cut to four lines', (
    tester,
  ) async {
    final words = List.generate(200, (i) => 'كلمة$i').join(' ');
    await open(
      tester,
      given: (h) => h.source.saved = [
        saved('sahih-bukhari', '1', text: words),
        saved('sahih-bukhari', '8', text: 'قال «$words»'),
      ],
    );
    final [start, quoted] = tester
        .widgetList<HadithExcerpt>(find.byType(HadithExcerpt))
        .map(
          (excerpt) => find.descendant(
            of: find.byWidget(excerpt),
            matching: find.byType(Text),
          ),
        )
        .toList();
    final shown = tester.widget<Text>(start).data!;
    expect(shown, endsWith('…'));
    expect('$words ', startsWith('${shown.substring(0, shown.length - 1)} '));
    expect(tester.widget<Text>(quoted).data, '«$words»');
    expect(
      tester.getSize(quoted).height,
      greaterThan(tester.getSize(start).height * 3),
    );
  });

  testWidgets('the introduction is named so, also when it is removed', (
    tester,
  ) async {
    await open(
      tester,
      given: (h) => h.source.saved = [saved('sahih-muslim', '0', text: 'نص')],
    );
    expect(find.text('المقدمة'), findsOneWidget);
    await tester.tap(find.byTooltip('إزالة المقدمة من الأحاديث المحفوظة'));
    await tester.pumpAndSettle();
    expect(find.text('أُزيلت المقدمة من الأحاديث المحفوظة'), findsOneWidget);
  });

  testWidgets('a row opens its hadith with its text', (tester) async {
    final h = await open(tester);
    await tester.tap(find.text('«أولى ثانية»'));
    await tester.pumpAndSettle();
    final args = h.pushed.last.extra! as HadithArgs;
    expect((args.bookSlug, args.number), ('sahih-bukhari', '1'));
    expect(args.hadith!.arabicHadith, 'قال «أولى ثانية» ثم');
    expect(args.reading, isFalse);
  });

  testWidgets('a removed one comes back to its place', (tester) async {
    final h = await open(tester);
    final before = h.bookmarks.state.bookmarks.toList();
    await remove(tester, '٨');
    expect(find.text('٣ أحاديث'), findsOneWidget);
    expect(find.text('أُزيل الحديث ٨ من الأحاديث المحفوظة'), findsOneWidget);
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(find.text('نص بلا كلام منقول'), findsOneWidget);
    expect(h.bookmarks.state.bookmarks.toList(), before);
  });

  testWidgets('a removal or an undo that fails says so', (tester) async {
    final h = await open(tester);
    await remove(tester, '٨');
    h.source.failure = const CacheFailure('');
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر حفظ الحديث'), findsOneWidget);
    await remove(tester, '٩');
    expect(find.text('تعذّرت إزالة الحديث من المحفوظات'), findsOneWidget);
    expect(find.text('«ثالثة رابعة»'), findsOneWidget);
  });

  testWidgets('a saved one of v1.4.0 gets its text and keeps it', (
    tester,
  ) async {
    final gate = Completer<void>();
    final h = await open(
      tester,
      settle: false,
      given: (h) => h.source
        ..saved = [saved('sahih-bukhari', '10')]
        ..gate = gate.future,
    );
    await tester.pump();
    expect(find.byType(HadithTextSkeleton), findsOneWidget);
    expect(find.text('كتاب الإيمان، الحديث ١٠'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('نص 10'), findsOneWidget);
    expect(h.source.keptTexts, hasLength(1));
  });

  testWidgets('offline it keeps its place and says what it needs', (
    tester,
  ) async {
    await open(
      tester,
      given: (h) => h.source
        ..saved = [saved('sahih-bukhari', '10')]
        ..failure = const NetworkFailure(''),
    );
    expect(find.text('كتاب الإيمان، الحديث ١٠'), findsOneWidget);
    expect(find.text('نص هذا الحديث يحتاج إلى اتصال'), findsOneWidget);
  });

  testWidgets('a text the source does not have or give says so', (
    tester,
  ) async {
    final h = await open(
      tester,
      given: (h) => h.source
        ..saved = [saved('sahih-bukhari', '10')]
        ..absent.add('10'),
    );
    expect(find.text('نص هذا الحديث غير متوفر في المصدر'), findsOneWidget);
    h.source.failure = const ServerFailure('الخادم لا يجيب');
    await h.bookmarks.loadTexts();
    await tester.pumpAndSettle();
    expect(find.text('الخادم لا يجيب'), findsOneWidget);
    expect(find.text('نص هذا الحديث يحتاج إلى اتصال'), findsNothing);
  });

  testWidgets('a list that could not be read is not empty, it is retried', (
    tester,
  ) async {
    final h = await open(tester, given: (h) => h.source.unreadable = true);
    expect(find.text('لا أحاديث محفوظة بعد'), findsNothing);
    h.source.unreadable = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('٤ أحاديث'), findsOneWidget);
  });

  group('an empty list', () {
    testWidgets('leads to the books when nothing was read', (tester) async {
      final h = await open(tester, given: (h) => h.source.saved = []);
      expect(find.text('لا أحاديث محفوظة بعد'), findsOneWidget);
      await tester.tap(find.text('كتب الحديث'));
      await tester.pumpAndSettle();
      expect(h.pushed.last.path, AppRouter.booksPath);
    });

    testWidgets('leads back to the last place', (tester) async {
      final h = await open(
        tester,
        given: (h) => h
          ..readAt('sahih-bukhari', '10')
          ..source.saved = [],
      );
      await tester.tap(find.text('متابعة القراءة'));
      await tester.pumpAndSettle();
      expect(
        h.pushed.last.extra,
        const KitabArgs(bookSlug: 'sahih-bukhari', kitabId: 2, number: '10'),
      );
    });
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
