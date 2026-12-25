import 'dart:async';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/config/startup.dart';
import 'package:quran_app/features/splash/presentation/pages/app_start.dart';
import 'package:quran_app/features/splash/presentation/pages/splash_page.dart';
import 'package:quran_app/features/splash/presentation/pages/start_failure_page.dart';

import '../../support/fonts.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<void> pump(
    WidgetTester tester,
    Future<void> Function() open, {
    String device = 'ar',
    double textScale = 1,
  }) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
    tester.platformDispatcher
      ..localeTestValue = Locale(device)
      ..textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    return tester.pumpWidget(
      AppStart(
        open: open,
        isStorageFull: isStorageFull,
        builder: (_) => const Directionality(
          textDirection: TextDirection.rtl,
          child: Text('the-app'),
        ),
      ),
    );
  }

  testWidgets('the splash leaves as soon as the data is open', (tester) async {
    final gate = Completer<void>();
    await pump(tester, () => gate.future);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.text('the-app'), findsNothing);
    gate.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('the-app'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.byType(SplashPage), findsNothing);
  });

  testWidgets('a failure says nothing was deleted, and retry opens the app', (
    tester,
  ) async {
    var tries = 0;
    final second = Completer<void>();
    await pump(tester, () {
      tries++;
      return tries == 1 ? Future.error(StateError('damaged')) : second.future;
    });
    await tester.pump();
    await tester.pump();
    expect(find.byType(StartFailurePage), findsOneWidget);
    expect(find.text('تعذّر فتح بيانات التطبيق'), findsOneWidget);
    expect(find.textContaining('لم يُحذف شيء'), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    await tester.tap(find.byType(TextButton), warnIfMissed: false);
    await tester.pump();
    expect(tries, 2);
    second.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.text('the-app'), findsOneWidget);
    expect(find.byType(StartFailurePage), findsNothing);
  });

  testWidgets('a full phone is named', (tester) async {
    await pump(
      tester,
      () => Future.error(
        const FileSystemException('write', 'x', OSError('No space', 28)),
      ),
      device: 'en',
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('storage is full'), findsOneWidget);
  });

  for (final device in ['ar', 'en']) {
    testWidgets('the failure page fits at 200% ($device)', (tester) async {
      await pump(
        tester,
        () => Future.error(StateError('x')),
        device: device,
        textScale: 2,
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(StartFailurePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
