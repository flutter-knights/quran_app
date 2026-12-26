import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_rose.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';

import '../../qibla_fixtures.dart';

void main() {
  late FakeCompass compass;
  late QiblaCubit cubit;
  late List<QiblaState> seen;

  void run(void Function(FakeAsync async) body, {bool isIOS = false}) =>
      fakeAsync((async) {
        compass = FakeCompass();
        cubit = qiblaCubit(compass, headingIsTrue: isIOS);
        seen = [];
        cubit.stream.listen(seen.add);
        body(async);
        if (!cubit.isClosed) cubit.close();
        async.flushMicrotasks();
      });

  void open(FakeAsync async, {Location location = cairo}) {
    cubit
      ..setLocation(location)
      ..wake();
    async.flushMicrotasks();
  }

  void face(FakeAsync async, double turn, {double? accuracy = 15}) {
    compass.send(bearing - turn, accuracy: accuracy);
    async.elapse(const Duration(milliseconds: 32));
  }

  QiblaCompass shown() => cubit.state.compass;

  group('direction', () {
    test('the location gives the facts before any reading', () {
      run((async) {
        expect(cubit.state.direction, isNull);
        open(async);
        expect(cubit.state.direction!.rose, CompassRose.se);
        expect(shown(), QiblaCompass.waiting);
        expect(cubit.angle.value, isNull);
      });
    });

    test('the turn is signed: right is positive, left is negative', () {
      run((async) {
        open(async);
        face(async, 40);
        expect((shown(), cubit.state.turn), (QiblaCompass.turning, 40));
        expect(cubit.angle.value, closeTo(40, 1e-6));
        face(async, -60);
        expect(cubit.state.turn, -60);
      });
    });

    test('it takes the short way across north', () {
      run((async) {
        open(async);
        compass.send(bearing - 344);
        async.flushMicrotasks();
        expect(cubit.state.turn, -16);
        compass.send(bearing + 344);
        async.flushMicrotasks();
        expect(cubit.state.turn, 16);
      });
    });

    test('beyond 150 degrees is behind', () {
      run((async) {
        open(async);
        face(async, 150);
        expect(cubit.state.isBehind, isFalse);
        face(async, 152);
        expect(cubit.state.isBehind, isTrue);
        face(async, -170);
        expect(cubit.state.isBehind, isTrue);
      });
    });

    test('Android adds the declination, iOS already sends true north', () {
      run((async) {
        cubit.close();
        cubit = qiblaCubit(compass, declination: 5, headingIsTrue: false);
        open(async);
        face(async, 40);
        expect(cubit.state.turn, 35);
      });
      run((async) {
        cubit.close();
        cubit = qiblaCubit(compass, declination: 5, headingIsTrue: true);
        open(async);
        face(async, 40);
        expect(cubit.state.turn, 40);
      });
    });

    test('noise around half a degree does not change the words', () {
      run((async) {
        open(async);
        face(async, 40.4);
        seen.clear();
        for (final turn in [40.6, 40.4, 40.55, 39.6]) {
          face(async, turn);
        }
        expect(seen, isEmpty);
        expect(cubit.angle.value, closeTo(39.6, 1e-6));
        face(async, 39.1);
        expect(cubit.state.turn, 39);
      });
    });
  });

  group('alignment', () {
    test('it is entered at 5 degrees and left after 7', () {
      run((async) {
        open(async);
        face(async, 5.2);
        expect(shown(), QiblaCompass.turning);
        face(async, 4.9);
        expect(shown(), QiblaCompass.aligned);
        expect(cubit.angle.value, 0);
        face(async, -6.9);
        expect(shown(), QiblaCompass.aligned);
        face(async, -7.1);
        expect((shown(), cubit.state.turn), (QiblaCompass.turning, -7));
        face(async, -6);
        expect(shown(), QiblaCompass.turning);
      });
    });

    test('it is one state for as long as it lasts', () {
      run((async) {
        open(async);
        for (final turn in [20.0, 3.0, -2.0, 6.0, 0.0, 1.0]) {
          face(async, turn);
        }
        expect(seen.where((s) => s.isAligned), hasLength(1));
      });
    });
  });

  group('accuracy', () {
    test('a poor accuracy withdraws the direction', () {
      run((async) {
        open(async);
        face(async, 40);
        face(async, 40, accuracy: 45);
        expect(shown(), QiblaCompass.inaccurate);
        expect(cubit.angle.value, isNull);
      });
    });

    test('an unreliable sensor withdraws it as well', () {
      run((async) {
        open(async);
        face(async, 40);
        face(async, 40, accuracy: null);
        expect(shown(), QiblaCompass.inaccurate);
      });
    });

    test('it is never aligned before the accuracy is back', () {
      run((async) {
        open(async);
        face(async, 0, accuracy: 45);
        face(async, 0, accuracy: 33);
        expect(seen.any((s) => s.isAligned), isFalse);
        expect(shown(), QiblaCompass.inaccurate);
        face(async, 0, accuracy: 30);
        expect(shown(), QiblaCompass.aligned);
      });
    });

    test('an accuracy that moves around the limit does not flicker', () {
      run((async) {
        open(async);
        face(async, 40, accuracy: 28);
        for (final accuracy in [31.0, 34.0, 30.0, 33.0]) {
          face(async, 40, accuracy: accuracy);
          expect(shown(), QiblaCompass.turning);
        }
      });
    });

    test('the first readings, still unrated, do not flash the calibration', () {
      run((async) {
        open(async);
        for (var i = 0; i < 5; i++) {
          face(async, 40, accuracy: null);
        }
        expect(shown(), QiblaCompass.waiting);
        face(async, 40);
        expect(shown(), QiblaCompass.turning);
        expect(seen.any((s) => s.compass == QiblaCompass.inaccurate), isFalse);
      });
    });

    test('a sensor that never rates itself ends in calibration', () {
      run((async) {
        open(async);
        for (var i = 0; i < 40; i++) {
          face(async, 40, accuracy: null);
        }
        expect(shown(), QiblaCompass.inaccurate);
      });
    });
  });

  group('silence', () {
    test('4 seconds without a reading remove the last direction', () {
      run((async) {
        open(async);
        face(async, 40);
        async.elapse(const Duration(milliseconds: 3900));
        expect(shown(), QiblaCompass.turning);
        async.elapse(const Duration(milliseconds: 100));
        expect(shown(), QiblaCompass.stopped);
        expect(cubit.angle.value, isNull);
      });
    });

    test(
      'a still phone is asked again before that and keeps its direction',
      () {
        run((async) {
          compass.onListen = () => compass.send(bearing - 40);
          open(async);
          async.elapse(const Duration(seconds: 20));
          expect(shown(), QiblaCompass.turning);
          expect(seen.any((s) => s.compass == QiblaCompass.stopped), isFalse);
        });
      },
    );

    test('a reading that returns brings the direction back', () {
      run((async) {
        open(async);
        face(async, 40);
        async.elapse(const Duration(seconds: 5));
        face(async, 30);
        expect((shown(), cubit.state.turn), (QiblaCompass.turning, 30));
      });
    });

    test('a restart listens again and waits for a new reading', () {
      run((async) {
        open(async);
        face(async, 40);
        async.elapse(const Duration(seconds: 5));
        final before = compass.listens;
        cubit.restart();
        async.flushMicrotasks();
        expect(compass.listens, before + 1);
        expect(shown(), QiblaCompass.waiting);
        async.elapse(const Duration(seconds: 4));
        expect(shown(), QiblaCompass.stopped);
      });
    });

    test('a stream error counts as silence', () {
      run((async) {
        open(async);
        face(async, 40);
        compass.fail();
        async.elapse(const Duration(seconds: 4));
        expect(shown(), QiblaCompass.stopped);
      });
    });
  });

  group('no sensor', () {
    test('Android that never sends a reading has no compass', () {
      run((async) {
        open(async);
        async.elapse(const Duration(seconds: 4));
        expect(shown(), QiblaCompass.missing);
      });
    });

    test('a second of empty readings is enough to know', () {
      run((async) {
        open(async);
        for (var i = 0; i < 32; i++) {
          compass.send(null);
          async.elapse(const Duration(milliseconds: 32));
        }
        expect(shown(), QiblaCompass.missing);
      });
    });

    test('an iPhone without the permission names the side, not a restart', () {
      run(isIOS: true, (async) {
        open(async);
        for (var i = 0; i < 200; i++) {
          compass.send(null);
          async.elapse(const Duration(milliseconds: 32));
        }
        expect(shown(), QiblaCompass.missing);
        face(async, 40);
        expect(shown(), QiblaCompass.turning);
      });
    });

    test('a still iPhone without the permission sends only a few', () {
      run(isIOS: true, (async) {
        open(async);
        for (var i = 0; i < 9; i++) {
          compass.send(null);
          async.elapse(const Duration(milliseconds: 500));
        }
        expect(shown(), QiblaCompass.missing);
      });
    });

    test('a few empty readings before the first real one do not count', () {
      run((async) {
        open(async);
        for (var i = 0; i < 5; i++) {
          compass.send(null);
          async.elapse(const Duration(milliseconds: 32));
        }
        face(async, 40);
        expect(shown(), QiblaCompass.turning);
      });
    });

    test('an iPhone always has a compass, so silence there is a stop', () {
      run(isIOS: true, (async) {
        open(async);
        async.elapse(const Duration(seconds: 4));
        expect(shown(), QiblaCompass.stopped);
      });
    });
  });

  group('location', () {
    test('a new location turns the line at once, without a new reading', () {
      run((async) {
        open(async);
        face(async, 40);
        final listens = compass.listens;
        cubit.setLocation(jakarta);
        async.flushMicrotasks();
        final expected = cubit.state.direction!.bearing - (bearing - 40);
        expect(cubit.state.turn, closeTo(expected - 360, .76));
        expect(compass.listens, listens);
      });
    });

    test('the last of two quick locations wins', () {
      run((async) {
        cubit
          ..setLocation(cairo)
          ..setLocation(jakarta)
          ..wake();
        async.flushMicrotasks();
        expect(cubit.state.direction!.rose, CompassRose.nw);
        expect(seen, hasLength(1));
      });
    });

    test('without a location the sensor stays off', () {
      run((async) {
        cubit.wake();
        async.elapse(const Duration(seconds: 5));
        expect(compass.listens, 0);
        expect(cubit.state, const QiblaState());
        cubit.setLocation(cairo);
        async.flushMicrotasks();
        expect(compass.listens, 1);
      });
    });
  });

  group('rest', () {
    test('nobody looking means no sensor, no direction and no timer', () {
      run((async) {
        open(async);
        face(async, 0);
        expect(cubit.state.isAligned, isTrue);
        cubit.rest();
        async.flushMicrotasks();
        expect(compass.isUsed, isFalse);
        expect(shown(), QiblaCompass.waiting);
        async.elapse(const Duration(minutes: 5));
        expect(shown(), QiblaCompass.waiting);
        expect(async.pendingTimers, isEmpty);
      });
    });

    test('the return starts a full wait of 4 seconds', () {
      run((async) {
        open(async);
        face(async, 40);
        async.elapse(const Duration(milliseconds: 2900));
        cubit.rest();
        async.elapse(const Duration(minutes: 1));
        cubit.wake();
        async.elapse(const Duration(milliseconds: 3900));
        expect(shown(), QiblaCompass.waiting);
        face(async, 40);
        expect(shown(), QiblaCompass.turning);
      });
    });

    test('a location that comes while resting does not start the sensor', () {
      run((async) {
        cubit.setLocation(cairo);
        async.flushMicrotasks();
        expect(compass.listens, 0);
      });
    });

    test('a phone known to have no compass does not start over', () {
      run((async) {
        open(async);
        async.elapse(const Duration(seconds: 4));
        seen.clear();
        cubit
          ..rest()
          ..wake();
        async.elapse(const Duration(seconds: 10));
        expect(seen, isEmpty);
        face(async, 40);
        expect(shown(), QiblaCompass.turning);
      });
    });

    test('closing leaves the sensor', () {
      run((async) {
        open(async);
        cubit.close();
        async.flushMicrotasks();
        expect(compass.isUsed, isFalse);
        expect(async.pendingTimers, isEmpty);
      });
    });
  });
}
