import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_shell.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';

import '../../support/app_harness.dart';

const _names = ['اليوم', 'المصحف', 'الأذكار', 'الحديث'];

GoRouter _router() {
  Widget page(int i, {bool root = true}) => AppPage(
    title: root ? 'p$i' : 'inner$i',
    root: root,
    child: ListView(
      primary: true,
      children: [
        for (var n = 0; n < 40; n++)
          SizedBox(height: 60, child: Text(root ? 'row$i-$n' : 'in$i-$n')),
      ],
    ),
  );
  return GoRouter(
    initialLocation: '/t0',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          for (var i = 0; i < 4; i++)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/t$i',
                  builder: (_, _) =>
                      i == 0 ? page(0) : BackToToday(child: page(i)),
                ),
                GoRoute(path: '/in$i', builder: (_, _) => page(i, root: false)),
              ],
            ),
        ],
      ),
    ],
  );
}

void main() {
  setUpAll(loadAppFonts);

  Finder tab(int i) => find.descendant(
    of: find.byType(Sections),
    matching: find.text(_names[i]),
  );

  testWidgets('each section keeps its place', (tester) async {
    final router = _router();
    await tester.pumpRouter(router);
    await tester.pumpAndSettle();
    await tester.tap(tab(1));
    await tester.pumpAndSettle();
    await tester.drag(find.text('row1-3'), const Offset(0, -300));
    router.push('/in1');
    await tester.pumpAndSettle();
    expect(find.text('inner1'), findsOneWidget);
    await tester.tap(tab(2));
    await tester.pumpAndSettle();
    expect(find.text('p2'), findsOneWidget);
    await tester.tap(tab(1));
    await tester.pumpAndSettle();
    expect(find.text('inner1'), findsOneWidget);
  });

  testWidgets('a second tap scrolls up, a third opens the section root', (
    tester,
  ) async {
    final router = _router();
    await tester.pumpRouter(router);
    await tester.pumpAndSettle();
    await tester.tap(tab(1));
    await tester.pumpAndSettle();
    router.push('/in1');
    await tester.pumpAndSettle();
    await tester.drag(find.text('in1-3'), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('in1-0'), findsNothing);
    await tester.tap(tab(1));
    await tester.pumpAndSettle();
    expect(find.text('in1-0'), findsOneWidget);
    await tester.tap(tab(1));
    await tester.pumpAndSettle();
    expect(find.text('p1'), findsOneWidget);
  });

  testWidgets('back leads to اليوم before it leaves the app', (tester) async {
    await tester.pumpRouter(_router());
    await tester.pumpAndSettle();
    await tester.tap(tab(3));
    await tester.pumpAndSettle();
    expect(find.text('p3'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('p0'), findsOneWidget);
  });

  testWidgets('tabs are named, sized and marked for a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpRouter(_router(), textScale: 2);
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      expect(
        tester.getSemantics(tab(i)),
        isSemantics(label: _names[i], isSelected: i == 0, hasTapAction: true),
      );
    }
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('a wide screen shows the sections at the side', (tester) async {
    await tester.pumpRouter(_router(), size: const Size(900, 1200));
    await tester.pumpAndSettle();
    final box = tester.getRect(find.byType(Sections));
    expect(box.width, lessThan(100));
    expect(box.right, 900);
    expect(tester.getSize(find.byType(TopBar).first).width, greaterThan(700));
  });
}
