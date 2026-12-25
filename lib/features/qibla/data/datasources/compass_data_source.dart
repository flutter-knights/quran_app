import 'dart:io' show Platform;

import 'package:flutter_compass/flutter_compass.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_reading.dart';

class CompassDataSource {
  CompassDataSource({Stream<CompassEvent?>? events, bool? isIOS})
    : _events = events ?? FlutterCompass.events,
      _isIOS = isIOS ?? Platform.isIOS;

  final Stream<CompassEvent?>? _events;
  final bool _isIOS;

  Stream<CompassReading> headingStream() =>
      _events?.map((event) {
        final heading = event?.heading;
        return CompassReading(
          heading: heading == null || !_isMeasured(heading) ? null : heading,
          accuracy: event?.accuracy,
        );
      }) ??
      Stream.value(const CompassReading());

  bool _isMeasured(double heading) => _isIOS
      ? !_iosWithoutTrueNorth.contains(heading)
      : !_isAndroidWithoutMagnetometer(heading);

  static const _iosWithoutTrueNorth = [-1.0, 89.0, 179.0, -91.0];

  static bool _isAndroidWithoutMagnetometer(double heading) =>
      heading.isNaN || heading == 0 || heading.abs() > 180;
}
