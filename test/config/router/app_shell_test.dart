import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/app_shell.dart';
import 'package:quran_app/core/widgets/layout/app_page.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/mini_player.dart';

import '../../features/quran_playback/presentation/player_harness.dart';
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
                GoRoute(path: '/t$i', builder: (_, _) => page(i)),
                GoRoute(path: '/in$i', builder: (_, _) => page(i, root: false)),
              ],
            ),
        ],
      ),
      GoRoute(path: '/above', builder: (_, _) => const Text('above')),
    ],
  );
}

extension on WidgetTester {
  Future<void> pumpShell(
    GoRouter router, {
    double textScale = 1,
    Size size = phone,
    String locale = 'ar',
    PlaybackState playing = const PlaybackState(),
  }) => pumpRouter(
    router,
    locale: locale,
    textScale: textScale,
    size: size,
    above: (_, app) => BlocProvider<PlaybackCubit>(
      create: (_) => FakePlayer(playing),
      child: app,
    ),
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
    await tester.pumpShell(router);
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
    await tester.pumpShell(router);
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

  testWidgets('a page of another section opens over this one, and back '
      'returns to it', (tester) async {
    final router = _router();
    await tester.pumpShell(router);
    await tester.pumpAndSettle();
    await tester.tap(tab(3));
    await tester.pumpAndSettle();
    router.push('/in3');
    await tester.pumpAndSettle();
    router.push('/in0');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('inner0').hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('inner3').hitTestable(), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('p3').hitTestable(), findsOneWidget);
  });

  testWidgets('back leads to اليوم before it leaves the app', (tester) async {
    await tester.pumpShell(_router());
    await tester.pumpAndSettle();
    await tester.tap(tab(3));
    await tester.pumpAndSettle();
    expect(find.text('p3'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('p0'), findsOneWidget);
  });

  testWidgets('the phone keeps handing back to the app off اليوم', (
    tester,
  ) async {
    final handled = <bool>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          handled.add(call.arguments as bool);
        }
        return null;
      },
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final router = _router();
    await tester.pumpShell(router);
    await tester.pumpAndSettle();
    for (final (index, handles) in [(1, true), (0, false), (1, true)]) {
      await tester.tap(tab(index));
      await tester.pumpAndSettle();
      expect(handled.last, handles, reason: 'tab $index');
    }
    router.push('/above');
    await tester.pumpAndSettle();
    expect(handled.last, isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(handled.last, isTrue);
  });

  testWidgets('tabs are named, sized and marked for a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpShell(_router(), textScale: 2);
    await tester.pumpAndSettle();
    for (var i = 0; i < 4; i++) {
      expect(
        tester.getSemantics(tab(i)),
        isSemantics(label: _names[i], isSelected: i == 0, hasTapAction: true),
      );
    }
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    expect(tester.takeException(), isNull);
    handle.dispose();
  });

  testWidgets('a wide screen shows the sections at the side', (tester) async {
    await tester.pumpShell(_router(), size: const Size(900, 1200));
    await tester.pumpAndSettle();
    final box = tester.getRect(find.byType(Sections));
    expect(box.width, lessThan(100));
    expect(box.right, 900);
    expect(tester.getSize(find.byType(TopBar).first).width, greaterThan(700));
    final width = tester.getSize(find.byType(Sections)).width;
    for (var i = 0; i < 4; i++) {
      final target = find.ancestor(of: tab(i), matching: find.byType(InkWell));
      expect(tester.getSize(target).width, greaterThan(width - 4));
    }
  });

  testWidgets('a recitation follows to every section', (tester) async {
    await tester.pumpShell(_router(), playing: listening());
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 4; i++) {
      await tester.tap(tab(i));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(MiniPlayer).hitTestable(), findsOneWidget);
    }
    expect(
      tester.getRect(find.byType(MiniPlayer)).bottom,
      tester.getRect(find.byType(Sections)).top,
    );
  });

  testWidgets('a low wide screen fits all sections beside the player', (
    tester,
  ) async {
    await tester.pumpShell(
      _router(),
      size: const Size(800, 320),
      playing: listening(),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    final box = tester.getRect(find.byType(Sections));
    for (var i = 0; i < 4; i++) {
      final target = tester.getRect(
        find.ancestor(of: tab(i), matching: find.byType(InkWell)),
      );
      expect(target.top, greaterThanOrEqualTo(box.top));
      expect(target.bottom, lessThanOrEqualTo(box.bottom + .1));
      expect(target.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('a wide screen docks the player at the bottom', (tester) async {
    await tester.pumpShell(
      _router(),
      size: const Size(900, 1200),
      playing: listening(),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.getRect(find.byType(MiniPlayer)).bottom, 1200);
  });

  testWidgets('a quiet wide screen ends its pages above the system bar', (
    tester,
  ) async {
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    await tester.pumpShell(_router(), size: const Size(900, 1200));
    await tester.pumpAndSettle();
    final page = find.byType(AppPage).first;
    expect(
      tester.getRect(page).bottom,
      1200 - 48 / tester.view.devicePixelRatio,
    );
    expect(MediaQuery.paddingOf(tester.element(page)).bottom, 0);
  });

  for (final locale in ['ar', 'en']) {
    testWidgets('the rail takes the cutout of its own side alone, $locale', (
      tester,
    ) async {
      tester.view.padding = const FakeViewPadding(left: 47, right: 47);
      tester.view.viewPadding = tester.view.padding;
      addTearDown(tester.view.reset);
      await tester.pumpShell(
        _router(),
        size: const Size(844, 390),
        locale: locale,
      );
      await tester.pumpAndSettle();
      final rail = tester.getRect(find.byType(Sections));
      final bar = tester.getRect(find.byType(TopBar).first);
      expect(rail.width, closeTo(88 + 47, 2.1));
      if (locale == 'ar') {
        expect(rail.right, 844);
        expect((bar.left, bar.right), (47, rail.left));
      } else {
        expect(rail.left, 0);
        expect((bar.left, bar.right), (rail.right, 844 - 47));
      }
    });
  }

  testWidgets('a low rail between system bars scrolls to every section', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
    addTearDown(tester.view.reset);
    await tester.pumpShell(
      _router(),
      size: const Size(800, 320),
      textScale: 1.3,
      playing: listening(),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(tab(3));
    await tester.pump();
    await tester.tap(tab(3));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('row3-0'), findsOneWidget);
  });
}
