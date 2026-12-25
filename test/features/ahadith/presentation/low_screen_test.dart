import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';

import 'hadith_harness.dart';

const _tabBar = 60;

void main() {
  setUpAll(loadAppFonts);

  const place = KitabArgs(bookSlug: 'sahih-bukhari', kitabId: 2, number: '10');

  for (final (name, path, extra) in [
    ('the books', AppRouter.booksPath, null),
    ('one book', AppRouter.ahadithPath, 'sahih-bukhari'),
    ('one kitab', AppRouter.kitabPath, place),
    ('saved hadith', AppRouter.savedHadithPath, null),
  ]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      for (final locale in ['ar', 'en']) {
        testWidgets('$name leaves room over the player on its side, '
            '$locale at $scale', (tester) async {
          tester.view.padding = const FakeViewPadding(top: 24);
          addTearDown(tester.view.reset);
          final h = HadithHarness()
            ..readAt('sahih-bukhari', '10')
            ..source.texts['10'] = realHadith('10')
            ..keep('sahih-bukhari', ['10']);
          await h.open(
            tester,
            path,
            extra: extra,
            locale: locale,
            textScale: scale,
            size: const Size(800, 272.0 + _tabBar),
          );
          expect(tester.takeException(), isNull);
          final scroll = find.descendant(
            of: find.byType(AppPage),
            matching: find.byType(Scrollable),
          );
          expect(
            tester.getSize(scroll.first).height,
            greaterThan(scale == 2 ? 32 : 48),
          );
        });
      }
    }
  }

  for (final (path, extra) in [
    (AppRouter.booksPath, null),
    (AppRouter.ahadithPath, 'sahih-bukhari'),
  ]) {
    for (final scale in [1.5, 2.0]) {
      testWidgets('$path holds in half of a split screen at $scale', (
        tester,
      ) async {
        final h = HadithHarness()
          ..readAt('sahih-bukhari', '10')
          ..source.texts['10'] = realHadith('10')
          ..keep('sahih-bukhari', ['10']);
        await h.open(
          tester,
          path,
          extra: extra,
          locale: 'en',
          textScale: scale,
          size: const Size(360, 390),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(AppButton).hitTestable(), findsOneWidget);
        final scroll = find.descendant(
          of: find.byType(AppPage),
          matching: find.byType(Scrollable),
        );
        expect(tester.getSize(scroll.first).height, greaterThan(24));
      });
    }
  }
}
