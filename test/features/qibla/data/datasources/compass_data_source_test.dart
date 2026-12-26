import 'package:flutter_compass/flutter_compass.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/qibla/data/datasources/compass_data_source.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_reading.dart';

void main() {
  Future<List<double?>> headings(List<double> raw, {required bool isIOS}) =>
      CompassDataSource(
        events: Stream.fromIterable([
          for (final heading in raw) CompassEvent.fromList([heading, 0, 15]),
        ]),
        isIOS: isIOS,
      ).headingStream().map((reading) => reading.heading).toList();

  test('passes the heading and its accuracy on', () {
    expect(
      CompassDataSource(
        events: Stream.value(CompassEvent.fromList([90, 0, 15])),
        isIOS: false,
      ).headingStream(),
      emits(const CompassReading(heading: 90, accuracy: 15)),
    );
  });

  test('an unknown accuracy stays unknown', () {
    expect(
      CompassDataSource(
        events: Stream.value(CompassEvent.fromList([90, 0, -1])),
        isIOS: false,
      ).headingStream(),
      emits(const CompassReading(heading: 90)),
    );
  });

  test('what Android sends without a magnetometer is no heading', () async {
    expect(
      await headings([
        0,
        -0.0,
        180.00000500895632,
        -180.00000500895632,
        double.nan,
      ], isIOS: false),
      everyElement(isNull),
    );
    expect(await headings([.01, -179.9], isIOS: false), [.01, -179.9]);
  });

  test('what iOS sends without true north is no heading', () async {
    expect(
      await headings([-1, 89, 179, -91], isIOS: true),
      everyElement(isNull),
    );
    expect(await headings([0, 88.7, 359.4, -60.2], isIOS: true), [
      0,
      88.7,
      359.4,
      -60.2,
    ]);
  });
}
