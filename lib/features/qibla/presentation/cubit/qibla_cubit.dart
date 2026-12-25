import 'dart:async';
import 'dart:io' show Platform;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_reading.dart';
import 'package:quran_app/features/qibla/domain/entities/qibla_direction.dart';
import 'package:quran_app/features/qibla/domain/usecases/get_magnetic_declination.dart';
import 'package:quran_app/features/qibla/domain/usecases/get_qibla_direction.dart';
import 'package:quran_app/features/qibla/domain/usecases/watch_compass_heading.dart';
import 'package:quran_app/features/qibla/domain/utils/qibla_calculator.dart';

part 'qibla_state.dart';

class QiblaCubit extends Cubit<QiblaState> {
  QiblaCubit({
    required GetQiblaDirection getQiblaDirection,
    required GetMagneticDeclination getMagneticDeclination,
    required WatchCompassHeading watchCompassHeading,
    bool? headingIsTrue,
  }) : _getQiblaDirection = getQiblaDirection,
       _getMagneticDeclination = getMagneticDeclination,
       _watchCompassHeading = watchCompassHeading,
       _headingIsTrue = headingIsTrue ?? Platform.isIOS,
       super(const QiblaState());

  static const _enterAligned = 5;
  static const _leaveAligned = 7;
  static const _trustAgainAt = 30;
  static const _distrustAbove = 35;
  static const _askAgainAfter = Duration(seconds: 3);
  static const _giveUpAfter = Duration(seconds: 1);
  static const _emptyReadings = 30;
  static const _unratedReadings = 15;

  final GetQiblaDirection _getQiblaDirection;
  final GetMagneticDeclination _getMagneticDeclination;
  final WatchCompassHeading _watchCompassHeading;
  final bool _headingIsTrue;

  final _angle = ValueNotifier<double?>(null);
  StreamSubscription<CompassReading>? _readings;
  Timer? _silence;
  double _declination = 0;
  double? _heading;
  bool _awake = false;
  bool _everRead = false;
  int _empty = 0;
  int _unrated = 0;
  int _locations = 0;

  ValueListenable<double?> get angle => _angle;

  Future<void> setLocation(Location location) async {
    final request = ++_locations;
    final direction = await _getQiblaDirection(location);
    final declination = await _getMagneticDeclination(
      DeclinationParams(
        latitude: location.latitude,
        longitude: location.longitude,
        date: DateTime.now(),
      ),
    );
    if (isClosed || request != _locations) return;
    _declination = declination;
    final isFirst = state.direction == null;
    emit(
      QiblaState(
        direction: direction,
        compass: state.compass,
        turn: state.turn,
      ),
    );
    if (isFirst) {
      restart();
    } else if (state.compass == QiblaCompass.turning || state.isAligned) {
      _point();
    }
  }

  void wake() {
    if (_awake) return;
    _awake = true;
    restart();
  }

  void rest() {
    _awake = false;
    _leaveSensor();
    _forgetReading();
  }

  void restart() {
    if (!_awake || state.direction == null) return;
    _empty = 0;
    _unrated = 0;
    _forgetReading();
    _listen();
    _expectReading();
  }

  void _forgetReading() {
    if (state.compass != QiblaCompass.missing) _withdraw(QiblaCompass.waiting);
  }

  void _listen() {
    _readings?.cancel();
    _readings = _watchCompassHeading(
      NoParams(),
    ).listen(_onReading, onError: (_) {});
  }

  void _leaveSensor() {
    _silence?.cancel();
    _readings?.cancel();
    _readings = null;
  }

  void _expectReading() {
    _silence?.cancel();
    _silence = Timer(_askAgainAfter, () {
      _silence = Timer(_giveUpAfter, _onSilence);
      _listen();
    });
  }

  void _onSilence() => _withdraw(
    _everRead || _headingIsTrue && _empty == 0
        ? QiblaCompass.stopped
        : QiblaCompass.missing,
  );

  void _onReading(CompassReading reading) {
    final heading = reading.heading;
    if (heading == null) {
      if (!_everRead && ++_empty == _emptyReadings) {
        _silence?.cancel();
        _withdraw(QiblaCompass.missing);
      }
      return;
    }
    _everRead = true;
    _heading = heading;
    _expectReading();
    final accuracy = reading.accuracy;
    if (accuracy == null &&
        state.compass == QiblaCompass.waiting &&
        ++_unrated < _unratedReadings) {
      return;
    }
    final limit = state.compass == QiblaCompass.inaccurate
        ? _trustAgainAt
        : _distrustAbove;
    accuracy == null || accuracy > limit
        ? _withdraw(QiblaCompass.inaccurate)
        : _point();
  }

  void _point() {
    final angle = QiblaCalculator.shortestTurn(
      QiblaCalculator.toTrueHeading(
        _heading!,
        declination: _declination,
        rawIsTrue: _headingIsTrue,
      ),
      state.direction!.bearing,
    );
    if (angle.abs() <= (state.isAligned ? _leaveAligned : _enterAligned)) {
      _angle.value = 0;
      _show(QiblaCompass.aligned);
      return;
    }
    _angle.value = angle;
    final keepsWords =
        state.compass == QiblaCompass.turning &&
        QiblaCalculator.shortestTurn(state.turn.toDouble(), angle).abs() < .75;
    _show(QiblaCompass.turning, turn: keepsWords ? state.turn : angle.round());
  }

  void _withdraw(QiblaCompass compass) {
    _angle.value = null;
    _show(compass);
  }

  void _show(QiblaCompass compass, {int turn = 0}) {
    if (state.compass == compass && state.turn == turn) return;
    emit(QiblaState(direction: state.direction, compass: compass, turn: turn));
  }

  @override
  Future<void> close() {
    _leaveSensor();
    _angle.dispose();
    return super.close();
  }
}
