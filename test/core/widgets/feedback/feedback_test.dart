import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/feedback/app_dialog.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/feedback/read_first.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../support/app_harness.dart';

void main() {
  Widget opener(void Function(BuildContext) open) => Scaffold(
    body: Builder(
      builder: (context) =>
          TextButton(onPressed: () => open(context), child: const Text('open')),
    ),
  );

  testWidgets('a question grows from 0.96 in 200 ms', (tester) async {
    await tester.pumpApp(
      opener(
        (context) => confirmDialog(context, title: 'حذف؟', confirm: 'حذف'),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    final grow = find.ancestor(
      of: find.byType(AppDialog),
      matching: find.byType(ScaleTransition),
    );
    double scale() => tester.widget<ScaleTransition>(grow.first).scale.value;
    expect(scale(), .96);
    await tester.pump(const Duration(milliseconds: 100));
    expect(scale(), inExclusiveRange(.96, 1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(scale(), 1);
  });

  testWidgets('with a keyboard the safe answer has the focus', (tester) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    bool? answer;
    await tester.pumpApp(
      opener((context) async {
        answer = await confirmDialog(context, title: 'حذف؟', confirm: 'حذف');
      }),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(answer, isFalse);
  });

  testWidgets('a skeleton is still for its first 300 ms', (tester) async {
    await tester.pumpApp(const Scaffold(body: SkeletonRows(count: 2)));
    PaintingEffect? effect() => tester
        .widget<Skeletonizer>(find.byWidgetPredicate((w) => w is Skeletonizer))
        .effect;
    expect(effect(), isA<SolidColorEffect>());
    await tester.pump(const Duration(milliseconds: 290));
    expect(effect(), isA<SolidColorEffect>());
    await tester.pump(const Duration(milliseconds: 20));
    expect(effect(), isA<PulseEffect>());
  });

  for (final reader in [true, false]) {
    testWidgets(
      'a message ${reader ? 'stays with' : 'leaves without'} a screen reader',
      (tester) async {
        await tester.pumpApp(
          Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(accessibleNavigation: reader),
              child: ScaffoldMessenger(
                child: opener((context) => showAppSnack(context, 'تم')),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 9));
        await tester.pumpAndSettle();
        expect(find.text('تم'), reader ? findsOneWidget : findsNothing);
        if (!reader) return;
        await tester.tap(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.byType(IconButton),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('تم'), findsNothing);
      },
    );
  }

  testWidgets('a message that may not stay leaves with a screen reader', (
    tester,
  ) async {
    await tester.pumpApp(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(accessibleNavigation: true),
          child: ScaffoldMessenger(
            child: opener(
              (context) => showSnackOn(
                ScaffoldMessenger.of(context),
                'تم',
                mayStay: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('تم'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    await tester.pumpAndSettle();
    expect(find.text('تم'), findsNothing);
  });

  testWidgets('in large text the action stands under the message', (
    tester,
  ) async {
    const message = 'حُذفت العلامة من الصفحة';
    await tester.pumpApp(
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(accessibleNavigation: true),
          child: ScaffoldMessenger(
            child: opener(
              (context) => showAppSnack(
                context,
                message,
                actionLabel: 'تراجع',
                onAction: () {},
              ),
            ),
          ),
        ),
      ),
      textScale: 2,
      size: const Size(360, 640),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.text('تراجع')).top,
      greaterThanOrEqualTo(tester.getRect(find.text(message)).bottom),
    );
    expect(tester.getSize(find.text(message)).width, greaterThan(200));
  });

  testWidgets('a quick tap in a list leaves no button pressed', (tester) async {
    var taps = 0;
    await tester.pumpApp(
      Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              AppButton('متابعة', onPressed: () => taps++),
              const SizedBox(height: 2000),
            ],
          ),
        ),
      ),
    );
    final button = find.byType(AppButton);
    for (var i = 0; i < 2; i++) {
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(taps, i + 1);
      expect(
        tester
            .widget<AnimatedOpacity>(
              find.descendant(
                of: button,
                matching: find.byType(AnimatedOpacity),
              ),
            )
            .opacity,
        1,
      );
      expect(
        tester
            .widget<AnimatedScale>(
              find.descendant(of: button, matching: find.byType(AnimatedScale)),
            )
            .scale,
        1,
      );
    }
  });

  testWidgets('a filled button dims while it is pressed', (tester) async {
    await tester.pumpApp(
      Scaffold(
        body: Center(child: AppButton('متابعة', onPressed: () {})),
      ),
    );
    double opacity() => tester
        .widget<AnimatedOpacity>(
          find.descendant(
            of: find.byType(AppButton),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;
    expect(opacity(), 1);
    final press = await tester.press(find.text('متابعة'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(opacity(), .86);
    await press.up();
    await tester.pumpAndSettle();
    expect(opacity(), 1);
  });

  testWidgets('what is read first gets the focus', (tester) async {
    final handle = tester.ensureSemantics();
    final focused = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockDecodedMessageHandler(SystemChannels.accessibility, (
        message,
      ) async {
        final event = message! as Map;
        if (event['type'] == 'focus') focused.add(event['nodeId']);
        return null;
      });
    addTearDown(
      () => messenger.setMockDecodedMessageHandler(
        SystemChannels.accessibility,
        null,
      ),
    );
    await tester.pumpApp(
      Scaffold(
        body: ReadFirst(
          child: Semantics(container: true, child: const Text('العنوان')),
        ),
      ),
    );
    await tester.pump();
    expect(focused, [tester.getSemantics(find.text('العنوان')).id]);
    handle.dispose();
  });
}
