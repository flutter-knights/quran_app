import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/config/theme/semantic_colors.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';
import 'package:quran_app/features/search/presentation/widgets/hadith_rows.dart';
import 'package:quran_app/features/search/presentation/widgets/match_text.dart';

import '../../ahadith/hadith_fixture.dart';
import 'search_harness.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> push(
    WidgetTester tester,
    SearchHarness h,
    String path,
    Object extra, {
    String locale = 'ar',
    AppLook look = AppLook.light,
    double textScale = 1,
    bool grades = false,
  }) async {
    await h.open(
      tester,
      locale: locale,
      look: look,
      textScale: textScale,
      grades: grades,
    );
    h.router.push(path, extra: extra);
    await settle(tester);
  }

  final chips = find.byType(AppChip);

  group('matching hadith', () {
    testWidgets('one book, then all of them, then another', (tester) async {
      final h = SearchHarness()
        ..hadithCounts('الكهف', {'sahih-bukhari': 2, 'mishkat': 1});
      await push(tester, h, AppRouter.searchHadithPath, (
        query: 'الكهف',
        bookSlug: 'sahih-bukhari',
      ));
      expect(find.text('حديثان'), findsOneWidget);
      expect(find.byType(HadithMatchRow), findsNWidgets(2));
      await tester.tap(find.text('كل الكتب'));
      await settle(tester);
      expect(find.text('٣ أحاديث'), findsOneWidget);
      expect(find.byType(HadithMatchRow), findsNWidgets(3));
      await tester.tap(find.widgetWithText(AppChip, 'مشكاة المصابيح'));
      await settle(tester);
      expect(find.text('حديث واحد'), findsOneWidget);
      await tester.tap(find.byType(HadithMatchRow));
      await settle(tester);
      expect(
        h.pushed.lastWhere((visit) => visit.path == AppRouter.hadithPath).extra,
        HadithArgs(bookSlug: 'mishkat', number: firstOf('mishkat')),
      );
    });

    testWidgets('grades filter only where they are shown', (tester) async {
      final abu = bookOf('abu-dawood').entries;
      final [sahih, weak] = [
        for (final grade in [HadithStatus.sahih, HadithStatus.daeef])
          abu.firstWhere((entry) => entry.grade == grade).number,
      ];
      final h = SearchHarness()
        ..hadith('الكهف', {
          'abu-dawood': [sahih, weak],
          'mishkat': [bookOf('mishkat').entries.first.number],
        });
      await push(tester, h, AppRouter.searchHadithPath, (
        query: 'الكهف',
        bookSlug: 'abu-dawood',
      ), grades: true);
      await tester.tap(find.widgetWithText(AppChip, 'ضعيف'));
      await settle(tester);
      expect(find.byType(HadithMatchRow), findsOneWidget);
      final other = bookOf('mishkat').entries.first.grade;
      expect(other, isNot(HadithStatus.daeef));
      await tester.tap(find.widgetWithText(AppChip, 'مشكاة المصابيح'));
      await settle(tester);
      expect(find.text('لا نتائج مع هذه التصفية'), findsOneWidget);
      expect(find.text('مشكاة المصابيح، ضعيف'), findsOneWidget);
      await tester.tap(find.text('إزالة التصفية'));
      await settle(tester);
      expect(find.byType(HadithMatchRow), findsNWidgets(3));
    });

    testWidgets('one book and no grades have nothing to filter', (
      tester,
    ) async {
      final h = SearchHarness()..hadithCounts('الكهف', {'sahih-bukhari': 5});
      await push(tester, h, AppRouter.searchHadithPath, (
        query: 'الكهف',
        bookSlug: 'sahih-bukhari',
      ));
      expect(chips, findsNothing);
    });

    testWidgets('offline, what is on the phone stays readable', (tester) async {
      final h = SearchHarness()..hadithCounts('الكهف', {'sahih-bukhari': 2});
      final [one, _, ...] = bukhariFive;
      h.source
        ..failure = const NetworkFailure('')
        ..cached['sahih-bukhari'] = {one: textOf(one)};
      await push(tester, h, AppRouter.searchHadithPath, (
        query: 'الكهف',
        bookSlug: 'sahih-bukhari',
      ));
      expect(find.byType(HadithMatchText), findsOneWidget);
      expect(find.text('نص هذا الحديث يحتاج إلى اتصال'), findsOneWidget);
      expect(
        find.text('الكتب المنزّلة تُقرأ كاملة دون اتصال.'),
        findsOneWidget,
      );
    });

    testWidgets('in all books every book loads past its first page', (
      tester,
    ) async {
      final h = SearchHarness()
        ..hadithCounts('prayer', {'sahih-bukhari': 7, 'mishkat': 7});
      h.world.hadith.totals.addAll({'sahih-bukhari': 7, 'mishkat': 7});
      await push(tester, h, AppRouter.searchHadithPath, (
        query: 'prayer',
        bookSlug: null,
      ), locale: 'en');
      final list = find.byWidgetPredicate(
        (w) => w is ListView && w.primary == true,
      );
      for (var i = 0; i < 12; i++) {
        await tester.drag(list, const Offset(0, -500));
        await settle(tester);
      }
      expect(
        h.world.hadith.asked,
        containsAll([
          for (final slug in ['sahih-bukhari', 'mishkat'])
            for (final page in [2, 3]) '$slug prayer $page',
        ]),
      );
      expect(find.text('14 hadith'), findsOneWidget);
    });

    testWidgets('a next page that fails is named and loads on retry', (
      tester,
    ) async {
      final h = SearchHarness()..hadithCounts('prayer', {'sahih-bukhari': 5});
      h.world.hadith.totals['sahih-bukhari'] = 5;
      h.world.hadith.failingPages['sahih-bukhari'] = const NetworkFailure(
        'No connection',
      );
      await push(tester, h, AppRouter.searchHadithPath, (
        query: 'prayer',
        bookSlug: 'sahih-bukhari',
      ), locale: 'en');
      final list = find.byWidgetPredicate(
        (w) => w is ListView && w.primary == true,
      );
      await tester.dragUntilVisible(
        find.text('No connection'),
        list,
        const Offset(0, -120),
      );
      h.world.hadith.failingPages.clear();
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.text('No connection'), findsNothing);
      expect(find.text('5 hadith'), findsOneWidget);
    });

    testWidgets('a hadith without a text says so', (tester) async {
      final h = SearchHarness()..hadithCounts('الكهف', {'sahih-bukhari': 1});
      final [one, ...] = bukhariFive;
      h.source.texts[one] = textOf(one, arabic: ' ');
      await push(tester, h, AppRouter.searchHadithPath, (
        query: 'الكهف',
        bookSlug: 'sahih-bukhari',
      ));
      expect(tester.takeException(), isNull);
      expect(find.text('نص هذا الحديث غير متوفر في المصدر'), findsOneWidget);
    });
  });

  testWidgets('a word in many ayat shows a hundred and what is left', (
    tester,
  ) async {
    final h = SearchHarness();
    final ayat = (await h.world.findAnswer('الارض')).ayat;
    expect(ayat.length, greaterThan(100));
    await push(tester, h, AppRouter.searchAyatPath, (
      query: 'الارض',
      ayat: ayat.take(120).toList(),
    ));
    expect(find.text('١٢٠ آية بترتيب المصحف'), findsOneWidget);
    final list = find.byWidgetPredicate(
      (w) => w is ListView && w.primary == true,
    );
    await tester.dragUntilVisible(
      find.text('بقيت ٢٠ آية. إضافة كلمة أخرى تحدّد البحث.'),
      list,
      const Offset(0, -2000),
      maxIteration: 200,
    );
    expect(tester.takeException(), isNull);
  });

  for (final (locale, look, scale) in [
    ('ar', AppLook.light, 1.0),
    ('en', AppLook.dark, 1.0),
    ('ar', AppLook.sepia, 2.0),
    ('en', AppLook.light, 2.0),
  ]) {
    testWidgets('both pages fit: $locale, ${look.name}, $scale', (
      tester,
    ) async {
      final h = SearchHarness()
        ..hadithCounts('لدنك', {
          'sahih-bukhari': 2,
          'sahih-muslim': 2,
          'abu-dawood': 1,
          'mishkat': 1,
        });
      await push(
        tester,
        h,
        AppRouter.searchHadithPath,
        (query: 'لدنك', bookSlug: null),
        locale: locale,
        look: look,
        textScale: scale,
      );
      expect(find.byType(HadithMatchRow), findsWidgets);
      await expectUsable(tester);
      h.router.push(
        AppRouter.searchAyatPath,
        extra: (query: 'لدنك', ayat: (await h.world.findAnswer('لدنك')).ayat),
      );
      await settle(tester);
      expect(find.byType(AyahMatchText), findsWidgets);
      await expectUsable(tester);
    });
  }
}
