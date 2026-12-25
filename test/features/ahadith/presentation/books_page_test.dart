import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';

import 'hadith_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<HadithHarness> open(
    WidgetTester tester, {
    String locale = 'ar',
    double textScale = 1,
    Size size = phone,
    void Function(HadithHarness h)? given,
  }) async {
    final h = HadithHarness();
    given?.call(h);
    await h.open(
      tester,
      AppRouter.booksPath,
      locale: locale,
      textScale: textScale,
      size: size,
    );
    return h;
  }

  testWidgets('the seven books stand with their real counts', (tester) async {
    await open(tester);
    expect(find.text('صحيح البخاري'), findsOneWidget);
    expect(find.text('٧٢٧٦ حديثًا في ٩٩ كتابًا'), findsOneWidget);
    expect(find.text('٤٣٤١ حديثًا في ٣٩ كتابًا'), findsOneWidget);
    expect(find.text('مشكاة المصابيح'), findsOneWidget);
  });

  testWidgets('nothing is docked before anything was read', (tester) async {
    await open(tester);
    expect(find.byType(AppButton), findsNothing);
  });

  testWidgets('the last place opens where it stopped', (tester) async {
    final h = await open(
      tester,
      given: (h) => h
        ..readAt('sahih-bukhari', '10')
        ..source.texts['10'] = realHadith('10')
        ..keep('sahih-bukhari', ['10']),
    );
    expect(find.text('صحيح البخاري، كتاب الإيمان، الحديث ١٠'), findsOneWidget);
    expect(find.byType(HadithExcerpt), findsOneWidget);
    await tester.tap(find.text('متابعة القراءة'));
    await tester.pumpAndSettle();
    expect(h.pushed.last, (
      path: AppRouter.kitabPath,
      extra: const KitabArgs(
        bookSlug: 'sahih-bukhari',
        kitabId: 2,
        number: '10',
      ),
    ));
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets(
      'on a low screen over the player a book can be opened, $scale',
      (tester) async {
        tester.view.padding = const FakeViewPadding(top: 24);
        addTearDown(tester.view.reset);
        final h = await open(
          tester,
          textScale: scale,
          size: const Size(800, 272),
          given: (h) => h
            ..readAt('sahih-bukhari', '10')
            ..source.texts['10'] = realHadith('10')
            ..keep('sahih-bukhari', ['10']),
        );
        expect(tester.takeException(), isNull);
        final list = find.byType(Scrollable).first;
        expect(tester.getSize(list).height, greaterThanOrEqualTo(62));
        await tester.tap(find.text('صحيح البخاري'));
        await tester.pumpAndSettle();
        expect(h.pushed.last, (
          path: AppRouter.ahadithPath,
          extra: 'sahih-bukhari',
        ));
      },
    );
  }

  testWidgets('without its text the place stands alone', (tester) async {
    await open(tester, given: (h) => h.readAt('sahih-bukhari', '10'));
    expect(find.text('صحيح البخاري، كتاب الإيمان، الحديث ١٠'), findsOneWidget);
    expect(find.byType(HadithExcerpt), findsNothing);
  });

  testWidgets('a row tells how its download goes', (tester) async {
    final h = await open(tester);
    h.downloads.emit(
      const DownloadBookState(
        downloadedBooks: ['sahih-muslim'],
        progress: {'abu-dawood': 40, 'mishkat': 0},
        failed: {'sunan-nasai': NetworkFailure('لا اتصال')},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('٧٥٦٤ حديثًا في ٥٦ كتابًا، منزّل'), findsOneWidget);
    expect(find.text('جارٍ التنزيل، ٤٠٪'), findsOneWidget);
    expect(find.text('يبدأ التنزيل'), findsOneWidget);
    expect(find.text('لم يكتمل التنزيل'), findsOneWidget);
  });

  testWidgets('a finished download is told once, here', (tester) async {
    final h = await open(tester);
    final end = h.source.downloadOpens();
    h.downloads.downloadBook(bookSlug: 'abu-dawood');
    await tester.pumpAndSettle();
    end();
    await tester.pumpAndSettle();
    expect(find.text('اكتمل تنزيل سنن أبي داود'), findsOneWidget);
  });

  testWidgets('a download that ends on another page is told on the way back', (
    tester,
  ) async {
    final h = await open(tester);
    final end = h.source.downloadOpens();
    h.downloads.downloadBook(bookSlug: 'abu-dawood');
    h.router.go(AppRouter.homePath);
    await tester.pumpAndSettle();
    end();
    await tester.pumpAndSettle();
    expect(find.text('اكتمل تنزيل سنن أبي داود'), findsNothing);
    h.router.go(AppRouter.booksPath);
    await tester.pumpAndSettle();
    expect(find.text('اكتمل تنزيل سنن أبي داود'), findsOneWidget);
  });

  testWidgets('a download told on the page above is not told again', (
    tester,
  ) async {
    final h = await open(tester);
    final end = h.source.downloadOpens();
    h.router.push(AppRouter.ahadithPath, extra: 'abu-dawood');
    await tester.pumpAndSettle();
    h.downloads.downloadBook(bookSlug: 'abu-dawood');
    end();
    await tester.pumpAndSettle();
    expect(find.text('اكتمل تنزيل سنن أبي داود'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    h.router.pop();
    await tester.pumpAndSettle();
    expect(find.text('اكتمل تنزيل سنن أبي داود'), findsNothing);
  });

  testWidgets('a download that was already running is told too', (
    tester,
  ) async {
    late void Function() end;
    await open(
      tester,
      given: (h) {
        end = h.source.downloadOpens();
        h.downloads.downloadBook(bookSlug: 'abu-dawood');
      },
    );
    end();
    await tester.pumpAndSettle();
    expect(find.text('اكتمل تنزيل سنن أبي داود'), findsOneWidget);
  });

  testWidgets('a book, the saved list and search open', (tester) async {
    final h = await open(tester);
    await tester.tap(find.text('سنن ابن ماجه'));
    await tester.pumpAndSettle();
    expect(h.pushed.last, (path: AppRouter.ahadithPath, extra: 'ibn-e-majah'));
    h.router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('الأحاديث المحفوظة'));
    await tester.pumpAndSettle();
    expect(h.pushed.last.path, AppRouter.savedHadithPath);
    h.router.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('بحث'));
    await tester.pumpAndSettle();
    expect(h.pushed.last, (path: AppRouter.searchPath, extra: null));
  });

  for (final locale in ['ar', 'en']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('it can be used in $locale at $scale', (tester) async {
        final semantics = tester.ensureSemantics();
        await open(
          tester,
          locale: locale,
          textScale: scale,
          given: (h) => h
            ..readAt('sahih-bukhari', '10')
            ..keep('sahih-bukhari', ['10']),
        );
        await expectUsable(tester);
        semantics.dispose();
      });
    }
  }

  testWidgets('it stands on the page colour of each look', (tester) async {
    for (final look in AppLook.values) {
      final h = HadithHarness();
      await h.open(tester, AppRouter.booksPath, look: look);
      final scaffold = tester.element(find.byType(Scaffold).last);
      expect(
        Theme.of(scaffold).scaffoldBackgroundColor,
        FurqanColors.of(look).page,
      );
      await tester.pumpWidget(const SizedBox());
      await resetHadith();
    }
  });
}
