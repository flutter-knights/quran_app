import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/widgets/design/app_screen_app_bar.dart';
import 'package:quran_app/core/widgets/design/icon_chip.dart';

void main() {
  testWidgets('a long title gives way to two trailing chips at 360 px', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(360, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const title = 'Glorification and seeking forgiveness, morning and evening';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppScreenAppBar(
            title: title,
            label: '4 of 12',
            trailing: Row(
              spacing: 8,
              children: [
                IconChip(icon: SizedBox()),
                IconChip(icon: SizedBox()),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text(title)).height, lessThan(32));
    expect(tester.getSize(find.byType(IconChip).last).width, 38);
  });

  testWidgets('the back chip is a named button', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: AppScreenAppBar(title: 'Travel')),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(
      tester.getSemantics(find.byType(IconChip)),
      isSemantics(label: 'Back', isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });

  testWidgets('it keeps 60 px and grows only for large text', (tester) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    Future<double> heightAt(double scale) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Align(
              alignment: Alignment.topCenter,
              child: AppScreenAppBar(title: 'السفر', label: '٢ من ٥'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      return tester.getSize(find.byType(AppScreenAppBar)).height;
    }

    expect(await heightAt(1), 60);
    expect(await heightAt(3), greaterThan(60));
  });
}
