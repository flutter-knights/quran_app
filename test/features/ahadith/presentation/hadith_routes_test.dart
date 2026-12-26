import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_routes.dart';

import '../hadith_fixture.dart';
import 'hadith_harness.dart';

void main() {
  const faith = KitabArgs(bookSlug: 'sahih-bukhari', kitabId: 2);
  const tenth = HadithArgs(bookSlug: 'sahih-bukhari', number: '10');

  List<String> shownPaths(GoRouter router) => [
    for (final match in router.routerDelegate.currentConfiguration.matches)
      if (match is ShellRouteMatch)
        for (final inner in match.matches) inner.matchedLocation
      else
        match.matchedLocation,
  ];

  test('a hadith opens from its new args, the old record or a number', () {
    final hadith = textOf('10');
    final old = HadithArgs.from((hadith: hadith, bookSlug: 'sahih-bukhari'));
    expect(old.number, '10');
    expect(old.hadith, hadith);
    expect(HadithArgs.from(tenth), tenth);
    expect(HadithArgs.from((bookSlug: 'sahih-bukhari', number: '10')), tenth);
    expect(() => HadithArgs.from(null), throwsArgumentError);
  });

  testWidgets('contents from a reading page go back to the open contents', (
    tester,
  ) async {
    final h = HadithHarness();
    await h.open(tester, AppRouter.booksPath);
    h.router.push(AppRouter.ahadithPath, extra: 'sahih-bukhari');
    await tester.pumpAndSettle();
    h.router.push(AppRouter.kitabPath, extra: faith);
    await tester.pumpAndSettle();
    h.router.push(AppRouter.hadithPath, extra: tenth);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('محتويات الكتاب'));
    await tester.pumpAndSettle();
    expect(shownPaths(h.router), [AppRouter.booksPath, AppRouter.ahadithPath]);
    expect(find.text('tab 1'), findsOneWidget);
  });

  testWidgets('contents open above the books after a direct reading', (
    tester,
  ) async {
    final h = HadithHarness();
    await h.open(tester, AppRouter.booksPath);
    h.router.push(AppRouter.kitabPath, extra: faith);
    await tester.pumpAndSettle();
    await tester.tap(find.text('المحتويات'));
    await tester.pumpAndSettle();
    expect(shownPaths(h.router), [AppRouter.booksPath, AppRouter.ahadithPath]);
    expect(find.text('٩٩ كتابًا، ٧٢٧٦ حديثًا'), findsOneWidget);
    h.router.pop();
    await tester.pumpAndSettle();
    expect(shownPaths(h.router), [AppRouter.booksPath]);
  });

  testWidgets('contents open from اليوم and return to it', (tester) async {
    final h = HadithHarness();
    await h.open(tester, AppRouter.homePath);
    h.router.push(AppRouter.hadithPath, extra: tenth);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('محتويات الكتاب'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('٩٩ كتابًا، ٧٢٧٦ حديثًا'), findsOneWidget);
    expect(shownPaths(h.router), [AppRouter.homePath, AppRouter.ahadithPath]);
    h.router.pop();
    await tester.pumpAndSettle();
    expect(shownPaths(h.router), [AppRouter.homePath]);
  });
}
