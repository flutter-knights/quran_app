import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/utils/screen_wake.dart';
import 'package:quran_app/features/adhkar/presentation/utils/session_wake.dart';
import 'package:quran_app/features/adhkar/presentation/utils/settle_gate.dart';

import '../adhkar_fixture.dart';

class RecordingWake extends ScreenWake {
  final calls = <bool>[];

  @override
  Future<void> set(bool on) async => calls.add(on);
}

void main() {
  const ms = Duration(milliseconds: 1);

  group('the wait after a dhikr', () {
    final once = dhikr('after-prayer-tahlil');
    final thirtyThree = dhikr('after-prayer-tasbih');

    test('is short and fixed only before a repeated dhikr not yet done', () {
      expect(settleAfter(thirtyThree, thirtyThree, nextComplete: false), (
        wait: ms * 400,
        restarts: false,
      ));
      expect(settleAfter(thirtyThree, thirtyThree, nextComplete: true), (
        wait: ms * 700,
        restarts: true,
      ));
    });

    test('waits for quiet before a one-time dhikr or the end', () {
      expect(settleAfter(thirtyThree, once, nextComplete: false), (
        wait: ms * 700,
        restarts: true,
      ));
      expect(settleAfter(once, once, nextComplete: false), (
        wait: ms * 350,
        restarts: true,
      ));
      expect(settleAfter(thirtyThree, null, nextComplete: false), (
        wait: ms * 700,
        restarts: true,
      ));
    });
  });

  testWidgets('touches keep a restarting wait open until 700 quiet ms', (
    tester,
  ) async {
    var settled = 0;
    final gate = SettleGate();
    addTearDown(gate.dispose);
    gate.settle((wait: ms * 700, restarts: true), () => settled++);
    for (var i = 0; i < 6; i++) {
      await tester.pump(ms * 350);
      gate.touched();
    }
    expect(settled, 0);
    await tester.pump(ms * 699);
    expect(settled, 0);
    await tester.pump(ms);
    expect(settled, 1);
  });

  testWidgets('touches do not hold back a fixed wait', (tester) async {
    var settled = 0;
    final gate = SettleGate();
    addTearDown(gate.dispose);
    gate.settle((wait: ms * 400, restarts: false), () => settled++);
    await tester.pump(ms * 300);
    gate.touched();
    await tester.pump(ms * 100);
    expect(settled, 1);
  });

  test('a finger that went down before the move does not count after it', () {
    final gate = SettleGate();
    addTearDown(gate.dispose);
    final early = gate.press();
    expect(early, isNotNull);
    gate.settle((wait: ms * 700, restarts: true), () {});
    expect(gate.press(), isNull);
    expect(gate.release(early), isFalse);
    gate.ready();
    expect(gate.release(early), isFalse);
    expect(gate.release(null), isFalse);
    expect(gate.release(gate.press()), isTrue);
  });

  testWidgets('cancelling a pending move accepts touches again', (
    tester,
  ) async {
    var settled = 0;
    final gate = SettleGate();
    addTearDown(gate.dispose);
    gate
      ..settle((wait: ms * 700, restarts: true), () => settled++)
      ..cancel();
    expect(gate.release(gate.press()), isTrue);
    await tester.pump(const Duration(seconds: 2));
    expect(settled, 0);
  });

  test('cancelling with nothing pending does not open a held gate', () {
    final gate = SettleGate()..hold();
    gate.cancel();
    expect(gate.accepting, isFalse);
  });

  testWidgets('the screen stays awake for five minutes after a touch', (
    tester,
  ) async {
    final screen = RecordingWake();
    final wake = SessionWake(screen)..touched();
    expect(screen.calls, [true]);
    await tester.pump(const Duration(minutes: 4));
    wake.touched();
    await tester.pump(const Duration(minutes: 4));
    expect(screen.calls, [true]);
    await tester.pump(const Duration(minutes: 1));
    expect(screen.calls, [true, false]);
    wake.touched();
    expect(screen.calls.last, isTrue);
    wake.release();
    expect(screen.calls.last, isFalse);
  });
}
