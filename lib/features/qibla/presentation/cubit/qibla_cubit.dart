import 'dart:async';
import 'dart:io' show Platform;

import 'package:equatable/equatable.dart';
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
    required this.getQiblaDirection,
    required this.getMagneticDeclination,
    required this.watchCompassHeading,
    DateTime Function()? now,
    bool? rawHeadingIsTrue,
    this.sensorTimeout = const Duration(seconds: 4),
  }) : _now = now ?? DateTime.now,
       _rawHeadingIsTrue = rawHeadingIsTrue ?? Platform.isIOS,
       super(const QiblaInitial());

  final GetQiblaDirection getQiblaDirection;
  final GetMagneticDeclination getMagneticDeclination;
  final WatchCompassHeading watchCompassHeading;
  final Duration sensorTimeout;

  final DateTime Function() _now;
  final bool _rawHeadingIsTrue;

  StreamSubscription<CompassReading>? _compassSub;
  Timer? _sensorTimer;
  double _declination = 0;

  Future<void> setLocation(Location location) async {
    if (isClosed) return;
    if (state is QiblaInitial) emit(const QiblaLoading());
    final direction = await getQiblaDirection(location);
    _declination = await getMagneticDeclination(
      DeclinationParams(
        latitude: location.latitude,
        longitude: location.longitude,
        date: _now(),
      ),
    );
    if (isClosed) return;
    final current = state;
    if (current is QiblaLoaded &&
        (current.direction.bearing - direction.bearing).abs() < 0.5) {
      // Near-identical re-emit (cached -> fresh location): refresh the facts but
      // keep the live compass subscription running (no needle dropout/restart).
      emit(
        QiblaLoaded(
          direction: direction,
          locationName: _locationName(location),
          hasCompass: current.hasCompass,
          trueHeading: current.trueHeading,
          accuracy: current.accuracy,
        ),
      );
      return;
    }

    emit(
      QiblaLoaded(
        direction: direction,
        locationName: _locationName(location),
        hasCompass: true, // optimistic; flipped false on null/timeout
      ),
    );

    _listenToCompass();
  }

  Future<void> recalibrate() async {
    final current = state;
    if (current is! QiblaLoaded) return;
    emit(current.copyWith(hasCompass: true));
    _listenToCompass();
  }

  void _listenToCompass() {
    _sensorTimer?.cancel();
    _compassSub?.cancel();

    // No reading within the timeout => treat as "no compass".
    _sensorTimer = Timer(sensorTimeout, () {
      final s = state;
      if (!isClosed && s is QiblaLoaded && s.trueHeading == null) {
        emit(s.copyWith(hasCompass: false));
      }
    });

    _compassSub = watchCompassHeading(NoParams()).listen((reading) {
      if (isClosed) return;
      final s = state;
      if (s is! QiblaLoaded) return;

      if (!reading.hasHeading) {
        _sensorTimer?.cancel();
        emit(s.copyWith(hasCompass: false));
        return;
      }

      _sensorTimer?.cancel();
      final trueHeading = QiblaCalculator.toTrueHeading(
        reading.heading!,
        declination: _declination,
        rawIsTrue: _rawHeadingIsTrue,
      );
      emit(
        s.copyWith(
          trueHeading: trueHeading,
          accuracy: reading.accuracy,
          hasCompass: true,
        ),
      );
    });
  }

  String? _locationName(Location l) {
    final city = l.city ?? l.enCity;
    final country = l.country ?? l.enCountry;
    if (city != null && country != null) return '$city, $country';
    return city ?? country;
  }

  @override
  Future<void> close() {
    _compassSub?.cancel();
    _sensorTimer?.cancel();
    return super.close();
  }
}
