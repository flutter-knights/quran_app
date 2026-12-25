import 'package:flutter/widgets.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_rose.dart';
import 'package:quran_app/features/qibla/domain/entities/qibla_direction.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';

String degreesText(BuildContext context, int degrees) {
  final s = PendingS.of(context);
  final count = degrees.toLocalized(context);
  return switch (degrees) {
    1 => s.qibla_degreeOne,
    2 => s.qibla_degreeTwo,
    _ when degrees % 100 >= 3 && degrees % 100 <= 10 => s.qibla_degreesFew(
      count,
    ),
    _ => s.qibla_degreesMany(count),
  };
}

extension QiblaDirectionWording on QiblaDirection {
  int get degrees => bearing.round() % 360;

  String side(PendingS s) => switch (rose) {
    CompassRose.n => s.qibla_north,
    CompassRose.ne => s.qibla_northEast,
    CompassRose.e => s.qibla_east,
    CompassRose.se => s.qibla_southEast,
    CompassRose.s => s.qibla_south,
    CompassRose.sw => s.qibla_southWest,
    CompassRose.w => s.qibla_west,
    CompassRose.nw => s.qibla_northWest,
  };
}

typedef QiblaWording = ({String name, String? sentence});

QiblaWording? qiblaWording(BuildContext context, QiblaState state) {
  final s = PendingS.of(context);
  final QiblaState(:direction, :compass, :turn) = state;
  return switch (compass) {
    _ when direction == null => null,
    QiblaCompass.waiting => null,
    QiblaCompass.turning => (
      name: state.isBehind
          ? s.qibla_behind
          : turn > 0
          ? s.qibla_right
          : s.qibla_left,
      sentence: s.qibla_turnPhone(degreesText(context, turn.abs())),
    ),
    QiblaCompass.aligned => (
      name: s.qibla_facing,
      sentence: s.qibla_facingBody,
    ),
    QiblaCompass.inaccurate => (
      name: s.qibla_calibrate,
      sentence: s.qibla_calibrateBody,
    ),
    QiblaCompass.stopped => (name: s.qibla_stopped, sentence: null),
    QiblaCompass.missing => (
      name: direction.side(s),
      sentence: s.qibla_clockwise(degreesText(context, direction.degrees)),
    ),
  };
}

String? drawnWording(BuildContext context, QiblaState state) {
  final s = PendingS.of(context);
  final degrees = degreesText(context, state.turn.abs());
  return switch (state.compass) {
    QiblaCompass.aligned => s.qibla_drawnFacing,
    QiblaCompass.turning when state.turn > 0 => s.qibla_drawnRight(degrees),
    QiblaCompass.turning => s.qibla_drawnLeft(degrees),
    _ => null,
  };
}
