import 'dart:async';

import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/qibla/domain/entities/compass_reading.dart';
import 'package:quran_app/features/qibla/domain/repositories/compass_repository.dart';
import 'package:quran_app/features/qibla/domain/usecases/get_magnetic_declination.dart';
import 'package:quran_app/features/qibla/domain/usecases/get_qibla_direction.dart';
import 'package:quran_app/features/qibla/domain/usecases/watch_compass_heading.dart';
import 'package:quran_app/features/qibla/domain/utils/qibla_calculator.dart';
import 'package:quran_app/features/qibla/presentation/cubit/qibla_cubit.dart';

const cairo = Location(
  latitude: 30.0444,
  longitude: 31.2357,
  city: 'القاهرة',
  enCity: 'Cairo',
  country: 'مصر',
  enCountry: 'Egypt',
);

const jakarta = Location(
  latitude: -6.2,
  longitude: 106.8,
  city: 'جاكرتا',
  enCity: 'Jakarta',
  country: 'إندونيسيا',
  enCountry: 'Indonesia',
);

final bearing = QiblaCalculator.bearingToKaaba(cairo.latitude, cairo.longitude);

class FakeCompass implements CompassRepository {
  late final _readings = StreamController<CompassReading>.broadcast(
    onListen: () {
      listens++;
      onListen?.call();
    },
  );
  void Function()? onListen;
  int listens = 0;

  bool get isUsed => _readings.hasListener;

  void send(double? heading, {double? accuracy = 15}) =>
      _readings.add(CompassReading(heading: heading, accuracy: accuracy));

  void fail() => _readings.addError(StateError('sensor'));

  @override
  Stream<CompassReading> watchHeading() => _readings.stream;
}

class _FixedDeclination implements GetMagneticDeclination {
  const _FixedDeclination(this.degrees);

  final double degrees;

  @override
  Future<double> call(DeclinationParams params) async => degrees;
}

QiblaCubit qiblaCubit(
  FakeCompass compass, {
  double declination = 0,
  bool headingIsTrue = false,
}) => QiblaCubit(
  getQiblaDirection: GetQiblaDirection(),
  getMagneticDeclination: _FixedDeclination(declination),
  watchCompassHeading: WatchCompassHeading(repository: compass),
  headingIsTrue: headingIsTrue,
);
