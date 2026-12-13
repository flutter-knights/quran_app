import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/presentation/pages/widgets/location_recovery_card.dart';
import 'package:quran_app/generated/l10n.dart';

void main() {
  Widget host(LocationIssue issue, Future<void> Function() onAction) =>
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
          body: LocationRecoveryCard(issue: issue, onAction: onAction),
        ),
      );

  FilledButton button(WidgetTester tester) =>
      tester.widget<FilledButton>(find.byType(FilledButton));

  testWidgets('denied shows Enable', (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(LocationIssue.denied, () async => taps++));
    await tester.pumpAndSettle();

    expect(find.text('Enable location'), findsOneWidget);
    expect(
      find.text('We use it only to compute accurate prayer times.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Enable location'));
    expect(taps, 1);
  });

  testWidgets('blocked and serviceOff show Open settings', (tester) async {
    for (final issue in [LocationIssue.blocked, LocationIssue.serviceOff]) {
      await tester.pumpWidget(host(issue, () async {}));
      await tester.pumpAndSettle();

      expect(find.text('Open settings'), findsOneWidget, reason: '$issue');
      expect(find.text('Enable location'), findsNothing, reason: '$issue');
    }
  });

  testWidgets('unavailable shows Try again and the not-found body', (
    tester,
  ) async {
    await tester.pumpWidget(host(LocationIssue.unavailable, () async {}));
    await tester.pumpAndSettle();

    expect(find.text('Try again'), findsOneWidget);
    expect(
      find.text('We couldn\'t find your location. Try again in a moment.'),
      findsOneWidget,
    );
    expect(
      find.text('We use it only to compute accurate prayer times.'),
      findsNothing,
    );
  });

  testWidgets('the button is disabled while onAction runs', (tester) async {
    final running = Completer<void>();
    var calls = 0;
    await tester.pumpWidget(
      host(LocationIssue.denied, () {
        calls++;
        return running.future;
      }),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FilledButton));
    await tester.pump();

    expect(button(tester).onPressed, isNull);
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);
    expect(calls, 1);

    running.complete();
    await tester.pump();

    expect(button(tester).onPressed, isNotNull);
  });
}
