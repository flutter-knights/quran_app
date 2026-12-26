import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_bookmark.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_place.dart';
import 'package:quran_app/features/ahadith/domain/entities/saved_hadith.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/book_offline_view.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/filter_sheet.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/kitab_hadith.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/text_size_panel.dart';

import '../hadith_fixture.dart';
import 'hadith_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  const faith = KitabArgs(bookSlug: 'sahih-bukhari', kitabId: 2);
  final funerals = ibnMajah.kutub.firstWhere((k) => k.number == 8);

  Future<HadithHarness> open(
    WidgetTester tester, {
    KitabArgs args = faith,
    String locale = 'ar',
    double textScale = 1,
    bool grades = false,
    bool settle = true,
    void Function(HadithHarness h)? given,
  }) async {
    final h = HadithHarness();
    given?.call(h);
    await h.open(
      tester,
      AppRouter.kitabPath,
      extra: args,
      locale: locale,
      textScale: textScale,
      grades: grades,
      settle: settle,
    );
    return h;
  }

  Finder scroll() => find.byType(CustomScrollView);

  testWidgets('the kitab name opens the page over its first hadith', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await open(tester);
    expect(find.text(BigName.stretch('الإيمان')), findsOneWidget);
    expect(find.text('صحيح البخاري، الكتاب ٢، ٥١ حديثًا'), findsOneWidget);
    expect(find.text('نص 8'), findsOneWidget);
    expect(find.text('٨'), findsOneWidget);
    expect(find.bySemanticsLabel('الحديث ٨\nنص 8'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('first come skeletons in the real layout', (tester) async {
    final gate = Completer<void>();
    await open(
      tester,
      settle: false,
      given: (h) => h.source.gate = gate.future,
    );
    expect(find.text(BigName.stretch('الإيمان')), findsOneWidget);
    expect(find.byType(KitabHadithSkeleton), findsWidgets);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(KitabHadithSkeleton), findsNothing);
    expect(find.text('نص 8'), findsOneWidget);
  });

  testWidgets('scrolling names the hadith in the bar and saves the place', (
    tester,
  ) async {
    final h = await open(tester);
    expect(h.places.state.byBook, isEmpty);
    await tester.drag(scroll(), const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.text('كتاب الإيمان'), findsOneWidget);
    expect(find.textContaining('صحيح البخاري، الحديث'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    final place = h.places.state.byBook['sahih-bukhari']!;
    expect(place.kitabId, 2);
    expect(int.parse(place.number), greaterThan(8));
  });

  testWidgets('a place opens at its hadith and reads back before it', (
    tester,
  ) async {
    await open(
      tester,
      args: const KitabArgs(
        bookSlug: 'sahih-bukhari',
        kitabId: 2,
        number: '30',
      ),
    );
    expect(tester.getTopLeft(find.text('نص 30')).dy, lessThan(120));
    await tester.drag(scroll(), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(find.text('نص 29'), findsOneWidget);
    await tester.fling(scroll(), const Offset(0, 4000), 9000);
    await tester.pumpAndSettle();
    expect(find.text(BigName.stretch('الإيمان')), findsOneWidget);
    expect(find.text('نص 7'), findsNothing);
  });

  testWidgets('the next kitab opens in the flow with its count', (
    tester,
  ) async {
    await open(
      tester,
      args: const KitabArgs(
        bookSlug: 'sahih-bukhari',
        kitabId: 2,
        number: '58',
      ),
    );
    expect(find.text('كتاب العلم'), findsOneWidget);
    expect(find.text('٧٦ حديثًا'), findsOneWidget);
  });

  testWidgets('the book ends with one quiet line', (tester) async {
    await open(
      tester,
      args: KitabArgs(
        bookSlug: 'sahih-bukhari',
        kitabId: bukhari.kutub.last.id,
        number: bukhari.entries.last.number,
      ),
    );
    await tester.drag(scroll(), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('نهاية صحيح البخاري'), findsOneWidget);
  });

  testWidgets('grouped numbers stack and an absent text says so', (
    tester,
  ) async {
    await open(
      tester,
      args: const KitabArgs(bookSlug: 'sahih-bukhari', number: '299'),
      given: (h) => h.source.texts['302'] = textOf('302', arabic: ' '),
    );
    for (final number in ['٢٩٩', '٣٠٠', '٣٠١']) {
      expect(find.text(number), findsOneWidget);
    }
    expect(find.text('نص هذا الحديث غير متوفر في المصدر'), findsOneWidget);
  });

  testWidgets('loading that stops keeps the text and goes on', (tester) async {
    final h = await open(
      tester,
      args: const KitabArgs(bookSlug: 'sahih-bukhari', number: '90'),
    );
    h.source.failure = const NetworkFailure('لا يوجد اتصال بالإنترنت.');
    await tester.drag(scroll(), const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.drag(scroll(), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(find.text('توقّف التحميل بعد الحديث ١٠٠'), findsOneWidget);
    expect(
      find.text(
        'لا يوجد اتصال بالإنترنت. كل ما سبق تحميله متاح للقراءة، وموضع القراءة محفوظ.',
      ),
      findsOneWidget,
    );
    expect(find.text('نص 100'), findsOneWidget);
    h.source.failure = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('توقّف التحميل بعد الحديث ١٠٠'), findsNothing);
    expect(find.text('نص 101'), findsOneWidget);
  });

  testWidgets('a first load that fails says why', (tester) async {
    final h = await open(
      tester,
      given: (h) => h.source.failure = const ServerFailure('الخادم لا يستجيب.'),
    );
    expect(find.text('تعذّر تحميل النصوص'), findsOneWidget);
    expect(find.text('الخادم لا يستجيب.'), findsOneWidget);
    h.source.failure = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('نص 8'), findsOneWidget);
  });

  group('a book never read, offline,', () {
    Future<HadithHarness> offline(
      WidgetTester tester, {
      double textScale = 1,
      String locale = 'ar',
    }) => open(
      tester,
      locale: locale,
      textScale: textScale,
      given: (h) {
        h
          ..keep('sahih-muslim', ['1'])
          ..downloads.emit(
            const DownloadBookState(downloadedBooks: ['ibn-e-majah']),
          );
        h.source
          ..failure = const NetworkFailure('لا يوجد اتصال بالإنترنت.')
          ..saved = const [
            SavedHadith(
              bookmark: HadithBookmark(
                bookSlug: 'sahih-bukhari',
                hadithNumber: '10',
              ),
            ),
          ];
      },
    );

    testWidgets('says the cause and what opens now', (tester) async {
      final h = await offline(tester);
      expect(find.text('النصوص غير متاحة الآن'), findsOneWidget);
      expect(
        find.text(
          'لا يوجد اتصال بالإنترنت، وهذا الكتاب غير منزّل على هذا الهاتف.',
        ),
        findsOneWidget,
      );
      expect(find.text('منزّل كاملًا، ٤٣٤١ حديثًا'), findsOneWidget);
      expect(find.text('ما سبق فتحه من نصوصه'), findsOneWidget);
      expect(find.text('محتويات صحيح البخاري'), findsOneWidget);
      expect(find.text('الأحاديث المحفوظة'), findsOneWidget);
      h.source.failure = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.byType(BookOfflineView), findsNothing);
      expect(find.text('نص 8'), findsOneWidget);
    });

    for (final locale in ['ar', 'en']) {
      testWidgets('can be used in $locale at 2.0', (tester) async {
        final semantics = tester.ensureSemantics();
        await offline(tester, textScale: 2, locale: locale);
        expect(find.byType(BookOfflineView), findsOneWidget);
        await expectUsable(tester);
        semantics.dispose();
      });
    }
  });

  testWidgets('a tap opens the hadith, which then leads the reading', (
    tester,
  ) async {
    final h = await open(tester);
    await tester.tap(find.text('نص 9'));
    await tester.pumpAndSettle();
    final args = h.pushed.last.extra! as HadithArgs;
    expect(args.number, '9');
    expect(args.reading, isTrue);
    expect(h.places.state.byBook['sahih-bukhari']!.number, '9');
    h.places.keep(
      const HadithPlace(bookSlug: 'sahih-bukhari', kitabId: 2, number: '40'),
    );
    h.router.pop();
    await tester.pumpAndSettle();
    expect(find.text('نص 40'), findsOneWidget);
    expect(tester.getTopLeft(find.text('نص 40')).dy, lessThan(120));
  });

  testWidgets('the text size panel takes the dock and sizes the text', (
    tester,
  ) async {
    final h = await open(tester);
    double size() => tester
        .widget<Text>(
          find.descendant(
            of: find.byType(HadithText).first,
            matching: find.byType(Text),
          ),
        )
        .style!
        .fontSize!;
    expect(size(), closeTo(23, .01));
    await tester.tap(find.text('حجم النص'));
    await tester.pumpAndSettle();
    expect(find.text('المحتويات'), findsNothing);
    await tester.tap(find.text('كبير'));
    await tester.pumpAndSettle();
    expect(size(), closeTo(27, .01));
    expect(h.size.state, HadithTextSize.large);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(TextSizePanel), findsNothing);
    expect(find.text('المحتويات'), findsOneWidget);
  });

  testWidgets('a panel that an offline book took away does not hold back', (
    tester,
  ) async {
    final gate = Completer<void>();
    final h = await open(tester);
    h.source
      ..gate = gate.future
      ..failure = const NetworkFailure('بلا نت');
    h.router.push(
      AppRouter.kitabPath,
      extra: const KitabArgs(bookSlug: 'sahih-muslim'),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('حجم النص').last);
    await tester.pump();
    expect(find.byType(TextSizePanel), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(BookOfflineView), findsOneWidget);
    expect(find.byType(TextSizePanel), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(BookOfflineView), findsNothing);
    expect(find.text('نص 8'), findsOneWidget);
  });

  testWidgets('a new text size keeps the hadith under the eye', (tester) async {
    final h = await open(
      tester,
      given: (h) {
        for (final entry in bukhari.entriesOf(kitabId: 2)) {
          h.source.texts[entry.number] = textOf(
            entry.number,
            arabic: '${entry.number} ${List.filled(60, 'كلمة').join(' ')}',
          );
        }
      },
    );
    for (var i = 0; i < 6; i++) {
      await tester.drag(scroll(), const Offset(0, -600));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    String named() =>
        tester.widget<Text>(find.textContaining('صحيح البخاري، الحديث')).data!;
    final before = named();
    for (final size in [HadithTextSize.largest, HadithTextSize.smallest]) {
      h.size.choose(size);
      await tester.pumpAndSettle();
      expect(named(), before);
    }
  });

  group('with grades hidden', () {
    testWidgets('no book has chips, tags or a filter', (tester) async {
      await open(
        tester,
        args: KitabArgs(
          bookSlug: 'ibn-e-majah',
          kitabId: funerals.id,
          grade: HadithStatus.daeef,
        ),
      );
      expect(find.byType(GradeChips), findsNothing);
      expect(find.byTooltip('تصفية'), findsNothing);
      expect(find.text('ضعيف'), findsNothing);
      expect(find.text('سنن ابن ماجه، الكتاب ٨، ٢٠٥ أحاديث'), findsOneWidget);
    });
  });

  group('with grades shown', () {
    Future<HadithHarness> graded(
      WidgetTester tester, {
      String locale = 'ar',
      double textScale = 1,
      HadithStatus? grade = HadithStatus.daeef,
    }) => open(
      tester,
      grades: true,
      locale: locale,
      textScale: textScale,
      args: KitabArgs(
        bookSlug: 'ibn-e-majah',
        kitabId: funerals.id,
        grade: grade,
      ),
    );

    testWidgets('a grade narrows the text and the count says so', (
      tester,
    ) async {
      await graded(tester);
      expect(
        find.text('سنن ابن ماجه، الكتاب ٨، ٧٥ حديثًا من ٢٠٥'),
        findsOneWidget,
      );
      expect(find.text('ضعيف ٧٥'), findsOneWidget);
      expect(find.text('نص 1437'), findsOneWidget);
      expect(find.text('ضعيف'), findsWidgets);
      await tester.tap(find.text('صحيح ١٣٠'));
      await tester.pumpAndSettle();
      expect(find.text('نص 1433'), findsOneWidget);
    });

    testWidgets('a book with one grade has no filter', (tester) async {
      await open(tester, grades: true);
      expect(find.byType(GradeChips), findsNothing);
      expect(find.text('المحتويات'), findsOneWidget);
    });

    testWidgets('the sheet opens at the kitab and applies at once', (
      tester,
    ) async {
      await graded(tester);
      await tester.tap(find.byTooltip('تصفية'));
      await tester.pumpAndSettle();
      expect(find.text('٧٥ حديثًا ضعيفًا في كتاب الجنائز'), findsOneWidget);
      expect(find.text('٨. الجنائز').hitTestable(), findsOneWidget);
      await tester.tap(find.text('٩. الصيام'));
      await tester.pumpAndSettle();
      expect(find.textContaining('في كتاب الصيام'), findsOneWidget);
      await tester.tap(find.text('مسح التصفية'));
      await tester.pumpAndSettle();
      expect(find.text('٤٣٤١ حديثًا'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'لا شيء هنا');
      await tester.pumpAndSettle();
      expect(find.text('لا كتاب بهذا الاسم'), findsOneWidget);
      expect(find.text('كل الكتب'), findsOneWidget);
      await tester.tap(find.byTooltip('إغلاق'));
      await tester.pumpAndSettle();
      expect(find.text('سنن ابن ماجه'), findsOneWidget);
      expect(find.text('نص 1'), findsOneWidget);
    });

    testWidgets('a filter that finds nothing says so and can be cleared', (
      tester,
    ) async {
      final h = await open(
        tester,
        grades: true,
        args: const KitabArgs(
          bookSlug: 'al-tirmidhi',
          kitabId: 157,
          grade: HadithStatus.daeef,
        ),
      );
      expect(find.text('لا أحاديث بهذه التصفية'), findsOneWidget);
      await tester.tap(find.text('مسح التصفية'));
      await tester.pumpAndSettle();
      expect(find.byType(KitabHadith), findsWidgets);
      expect(h.source.asked, isNotEmpty);
    });

    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('it can be used in $locale at $scale', (tester) async {
          final semantics = tester.ensureSemantics();
          await graded(tester, locale: locale, textScale: scale);
          await expectUsable(tester);
          await tester.tap(find.byTooltip(locale == 'ar' ? 'تصفية' : 'Filter'));
          await tester.pumpAndSettle();
          await expectUsable(tester);
          semantics.dispose();
        });
      }
    }
  });

  for (final locale in ['ar', 'en']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('it can be used in $locale at $scale', (tester) async {
        final semantics = tester.ensureSemantics();
        await open(tester, locale: locale, textScale: scale);
        await expectUsable(tester);
        await tester.drag(scroll(), const Offset(0, -700));
        await tester.pumpAndSettle();
        await expectUsable(tester);
        await tester.tap(find.text(locale == 'ar' ? 'حجم النص' : 'Text size'));
        await tester.pumpAndSettle();
        await expectUsable(tester);
        semantics.dispose();
      });
    }
  }
}
