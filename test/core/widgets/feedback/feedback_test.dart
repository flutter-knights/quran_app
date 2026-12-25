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
