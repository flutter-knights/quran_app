import 'dart:math' as math;

import 'package:quran_app/features/qibla/domain/entities/compass_rose.dart';

abstract class QiblaCalculator {
  static const double kaabaLat = 21.4225;
  static const double kaabaLon = 39.8262;
  static const double _earthRadiusKm = 6371.0;

  static double _rad(double deg) => deg * math.pi / 180.0;
  static double _deg(double rad) => rad * 180.0 / math.pi;
  static double normalize(double deg) => deg % 360.0;
  static double bearingToKaaba(double lat, double lon) {
    final phi1 = _rad(lat);
    final phi2 = _rad(kaabaLat);
    final dLambda = _rad(kaabaLon - lon);
    final y = math.sin(dLambda) * math.cos(phi2);
    final x =
        math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);
    return normalize(_deg(math.atan2(y, x)));
  }

  static double distanceToKaabaKm(double lat, double lon) {
    final phi1 = _rad(lat);
    final phi2 = _rad(kaabaLat);
    final dPhi = _rad(kaabaLat - lat);
    final dLambda = _rad(kaabaLon - lon);
    final a =
        math.sin(dPhi / 2) * math.sin(dPhi / 2) +
        math.cos(phi1) *
            math.cos(phi2) *
            math.sin(dLambda / 2) *
            math.sin(dLambda / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  static CompassRose roseFor(double bearing) {
    final b = normalize(bearing);
    final index = ((b + 22.5) ~/ 45) % 8;
    return CompassRose.values[index];
  }

  static double toTrueHeading(
    double rawHeading, {
    required double declination,
    required bool rawIsTrue,
  }) {
    final trueHeading = rawIsTrue ? rawHeading : rawHeading + declination;
    return normalize(trueHeading);
  }

  static double shortestTurn(double from, double to) {
    final turn = normalize(to - from);
    return turn > 180 ? turn - 360 : turn;
  }
}
