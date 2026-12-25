import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/download_sheet.dart';

import 'hadith_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<HadithHarness> open(
    WidgetTester tester, {
    String slug = 'sahih-bukhari',
    String locale = 'ar',
    double textScale = 1,
    void Function(HadithHarness h)? given,
  }) async {
    final h = HadithHarness();
    given?.call(h);
    await h.open(
      tester,
      AppRouter.ahadithPath,
      extra: slug,
      locale: locale,
      textScale: textScale,
    );
    return h;
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
  }

  testWidgets('the book stands over its kutub with the real counts', (
    tester,
  ) async {
    final h = await open(tester);
    expect(find.text('صحيح البخاري'), findsOneWidget);
    expect(find.text('٩٩ كتابًا، ٧٢٧٦ حديثًا'), findsOneWidget);
    expect(find.text('بدء الوحي'), findsOneWidget);
    expect(find.text('٥١ حديثًا'), findsOneWidget);
    expect(find.text('القراءة من الحديث ١'), findsOneWidget);
    await tester.tap(find.text('الإيمان'));
    await tester.pumpAndSettle();
    expect(h.pushed.last, (
      path: AppRouter.kitabPath,
      extra: const KitabArgs(bookSlug: 'sahih-bukhari', kitabId: 2),
    ));
  });

  testWidgets('a book never opened starts at its first hadith', (tester) async {
    final h = await open(tester, slug: 'sahih-muslim');
    await tester.tap(find.text('القراءة من الحديث ١'));
    await tester.pumpAndSettle();
    expect(
      h.pushed.last.extra,
      const KitabArgs(bookSlug: 'sahih-muslim', kitabId: 100, number: '1'),
    );
    expect(find.text('نص 1'), findsOneWidget);
    expect(find.text('نص 0'), findsNothing);
  });

  testWidgets('a place in the introduction is named so, and opens', (
    tester,
  ) async {
    final h = await open(
      tester,
      slug: 'sahih-muslim',
      given: (h) => h.readAt('sahih-muslim', '0'),
    );
    expect(find.text('آخر موضع: المقدمة'), findsOneWidget);
    await tester.tap(find.text('متابعة القراءة من المقدمة'));
    await tester.pumpAndSettle();
    expect(
      h.pushed.last.extra,
      const KitabArgs(bookSlug: 'sahih-muslim', kitabId: 100, number: '0'),
    );
    expect(find.text('نص 0'), findsOneWidget);
  });

  testWidgets('the last place is under its kitab and in the button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final h = await open(tester, given: (h) => h.readAt('sahih-bukhari', '10'));
    expect(find.text('آخر موضع: الحديث ١٠'), findsOneWidget);
    expect(
      find.bySemanticsLabel('الإيمان، ٥١ حديثًا، آخر موضع: الحديث ١٠'),
      findsOneWidget,
    );
    await tester.tap(find.text('متابعة القراءة من الحديث ١٠'));
    await tester.pumpAndSettle();
    expect(
      h.pushed.last.extra,
      const KitabArgs(bookSlug: 'sahih-bukhari', kitabId: 2, number: '10'),
    );
    semantics.dispose();
  });

  testWidgets('the name moves to the bar on scroll', (tester) async {
    await open(tester);
    expect(find.text('صحيح البخاري'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('صحيح البخاري')).dy, lessThan(56));
  });

  group('the field', () {
    testWidgets('filters kutub by name without hamza', (tester) async {
      await open(tester);
      await type(tester, 'الايمان');
      expect(find.text('الإيمان'), findsOneWidget);
      expect(find.text('العلم'), findsNothing);
      expect(find.byType(AppButton), findsNothing);
    });

    for (final typed in ['603', '٦٠٣']) {
      testWidgets('answers the number $typed and moves no place', (
        tester,
      ) async {
        final h = await open(tester);
        await type(tester, typed);
        await tester.tap(find.textContaining('الحديث ٦٠٣، كتاب الأذان'));
        await tester.pumpAndSettle();
        expect(h.pushed.last, (
          path: AppRouter.hadithPath,
          extra: const HadithArgs(bookSlug: 'sahih-bukhari', number: '603'),
        ));
        expect(h.places.state.byBook, isEmpty);
      });
    }

    testWidgets('finds a group by one of its numbers', (tester) async {
      await open(tester);
      await type(tester, '300');
      expect(find.textContaining('الأحاديث ٢٩٩، ٣٠٠، ٣٠١'), findsOneWidget);
    });

    testWidgets('shows its answer from the top of a scrolled list', (
      tester,
    ) async {
      await open(tester);
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -2500));
      await tester.pumpAndSettle();
      await type(tester, '١');
      expect(
        find.textContaining('الحديث ١، كتاب بدء الوحي').hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('says when nothing fits', (tester) async {
      await open(tester);
      await type(tester, '99999');
      expect(
        find.text('لا كتاب بهذا الاسم ولا حديث بهذا الرقم'),
        findsOneWidget,
      );
    });
  });

  testWidgets('search opens limited to this book', (tester) async {
    final h = await open(tester);
    await tester.tap(find.byTooltip('بحث'));
    await tester.pumpAndSettle();
    expect(h.pushed.last, (
      path: AppRouter.searchPath,
      extra: const HadithSearchScope('sahih-bukhari'),
    ));
  });

  group('the download', () {
    Finder icon() => find.byTooltip('تنزيل صحيح البخاري');

    testWidgets('says what it means before it starts', (tester) async {
      final h = await open(tester);
      await tester.tap(icon());
      await tester.pumpAndSettle();
      expect(
        find.text(
          'كل نصوص الكتاب وترجمتها الإنجليزية، ٧٢٧٦ حديثًا، على هذا الهاتف.',
        ),
        findsOneWidget,
      );
      expect(find.text('الحجم غير معروف قبل التنزيل'), findsOneWidget);
      expect(h.downloads.state.progress, isEmpty);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(find.byType(DownloadSheet), findsNothing);
      expect(h.downloads.state.progress, isEmpty);
    });

    testWidgets('starts from the sheet and can be cancelled', (tester) async {
      final h = await open(tester);
      h.source.downloadOpens();
      await tester.tap(icon());
      await tester.pumpAndSettle();
      await tester.tap(find.text('تنزيل الكتاب'));
      await tester.pumpAndSettle();
      expect(find.byType(DownloadSheet), findsNothing);
      expect(find.text('يبدأ التنزيل'), findsOneWidget);
      h.downloads.emit(
        const DownloadBookState(progress: {'sahih-bukhari': 40}),
      );
      await tester.pumpAndSettle();
      expect(find.text('٤٠٪'), findsOneWidget);
      await tester.tap(find.byTooltip('إلغاء التنزيل'));
      await tester.pumpAndSettle();
      expect(h.downloads.state.progress, isEmpty);
      expect(icon(), findsOneWidget);
    });

    testWidgets('cannot start without a connection', (tester) async {
      await open(tester, given: (h) => h.source.online = false);
      await tester.tap(icon());
      await tester.pumpAndSettle();
      expect(find.text('يلزم اتصال بالإنترنت لبدء التنزيل'), findsOneWidget);
      expect(
        tester
            .widget<AppButton>(find.widgetWithText(AppButton, 'تنزيل الكتاب'))
            .onPressed,
        isNull,
      );
    });

    AppButton start(WidgetTester tester) => tester.widget<AppButton>(
      find.widgetWithText(AppButton, 'تنزيل الكتاب'),
    );

    testWidgets('can start once the connection is back', (tester) async {
      final h = await open(tester, given: (h) => h.source.online = false);
      await tester.tap(icon());
      await tester.pumpAndSettle();
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(start(tester).onPressed, isNull);
      h.source.online = true;
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(start(tester).onPressed, isNotNull);
      expect(find.text('يلزم اتصال بالإنترنت لبدء التنزيل'), findsNothing);
    });

    testWidgets('looks for the connection when the app is back', (
      tester,
    ) async {
      final h = await open(tester, given: (h) => h.source.online = false);
      await tester.tap(icon());
      await tester.pumpAndSettle();
      h.source.online = true;
      resumeApp(tester);
      await tester.pumpAndSettle();
      expect(start(tester).onPressed, isNotNull);
    });

    testWidgets('after a full phone leads to storage and can start again', (
      tester,
    ) async {
      final h = await open(tester);
      h.downloads.emit(
        const DownloadBookState(
          failed: {'sahih-bukhari': StorageFullFailure('المساحة لا تكفي')},
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(icon());
      await tester.pumpAndSettle();
      expect(start(tester).onPressed, isNotNull);
      await tester.tap(find.text('التنزيلات والمساحة'));
      await tester.pumpAndSettle();
      expect(find.byType(DownloadSheet), findsNothing);
      expect(h.pushed.last.path, AppRouter.storagePath);
      expect(find.text('tab 1'), findsOneWidget);
      h.router.pop();
      await tester.pumpAndSettle();
      expect(find.text('صحيح البخاري'), findsOneWidget);
    });

    testWidgets('says that the space is not enough', (tester) async {
      final h = await open(tester);
      h.downloads.emit(
        const DownloadBookState(
          failed: {'sahih-bukhari': StorageFullFailure('المساحة لا تكفي')},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('المساحة لا تكفي'), findsOneWidget);
    });

    testWidgets('that stopped says why and goes on', (tester) async {
      final h = await open(tester);
      h.downloads.emit(
        const DownloadBookState(
          failed: {'sahih-bukhari': NetworkFailure('لا اتصال')},
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('لم يكتمل التنزيل'), findsOneWidget);
      expect(find.text('لا اتصال'), findsOneWidget);
      h.source.downloadOpens();
      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();
      expect(find.text('يبدأ التنزيل'), findsOneWidget);
      h.downloads.cancel('sahih-bukhari');
    });

    testWidgets('when done leaves a line and no icon', (tester) async {
      final h = await open(tester);
      h.downloads.emit(
        const DownloadBookState(downloadedBooks: ['sahih-bukhari']),
      );
      await tester.pumpAndSettle();
      expect(find.text('منزّل على هذا الهاتف'), findsOneWidget);
      expect(icon(), findsNothing);
    });
  });

  for (final locale in ['ar', 'en']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('it can be used in $locale at $scale', (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await open(
          tester,
          locale: locale,
          textScale: scale,
          given: (h) => h.readAt('sahih-bukhari', '10'),
        );
        await expectUsable(tester);
        await tester.tap(
          find.byTooltip(
            locale == 'ar' ? 'تنزيل صحيح البخاري' : 'Download Sahih al-Bukhari',
          ),
        );
        await tester.pumpAndSettle();
        await expectUsable(tester);
        h.downloads.emit(
          const DownloadBookState(
            failed: {'sahih-bukhari': StorageFullFailure('المساحة لا تكفي')},
          ),
        );
        await tester.pumpAndSettle();
        await expectUsable(tester);
        h.source.online = false;
        resumeApp(tester);
        await tester.pumpAndSettle();
        await expectUsable(tester);
        semantics.dispose();
      });
    }
  }
}
