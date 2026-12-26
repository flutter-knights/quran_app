import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:quran_app/config/router/alert_route.dart';
import 'package:quran_app/config/router/app_router.dart';
import 'package:quran_app/features/notifications/domain/entities/alert_destination.dart';

void main() {
  late GoRouter router;

  Future<void> pump(WidgetTester tester) async {
    GoRoute page(String path) => GoRoute(
      path: path,
      builder: (_, _) => Scaffold(body: Text('at $path')),
    );
    router = GoRouter(
      initialLocation: AppRouter.homePath,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (_, _, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                page(AppRouter.homePath),
                page(AppRouter.timesPath),
                page(AppRouter.alertsReliabilityPath),
              ],
            ),
            StatefulShellBranch(routes: [page(AppRouter.booksPath)]),
          ],
        ),
        page(AppRouter.mushafPath),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  }

  Finder at(String path) => find.text('at $path').hitTestable();

  testWidgets('an adhan opens the times over today', (tester) async {
    await pump(tester);
    openAlert(router, AlertDestination.times);
    await tester.pumpAndSettle();
    expect(at(AppRouter.timesPath), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();
    expect(at(AppRouter.homePath), findsOneWidget);
  });

  testWidgets('a late alert opens the status from another tab', (tester) async {
    await pump(tester);
    router.go(AppRouter.booksPath);
    await tester.pumpAndSettle();
    openAlert(router, AlertDestination.status);
    await tester.pumpAndSettle();
    expect(at(AppRouter.alertsReliabilityPath), findsOneWidget);
  });

  testWidgets('open sheets and full pages give way', (tester) async {
    await pump(tester);
    router.push(AppRouter.mushafPath);
    await tester.pumpAndSettle();
    showModalBottomSheet<void>(
      context: router.routerDelegate.navigatorKey.currentContext!,
      builder: (_) => const Text('sheet'),
    );
    await tester.pumpAndSettle();
    openAlert(router, AlertDestination.today);
    await tester.pumpAndSettle();
    expect(find.text('sheet'), findsNothing);
    expect(at(AppRouter.homePath), findsOneWidget);
  });

  testWidgets('a second tap stays where it is', (tester) async {
    await pump(tester);
    openAlert(router, AlertDestination.times);
    await tester.pumpAndSettle();
    openAlert(router, AlertDestination.times);
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(at(AppRouter.homePath), findsOneWidget);
  });
}
