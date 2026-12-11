import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/data/datasources/local/location_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/remote/location_remote_data_source.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/repositories/location_repository.dart';
import 'package:dartz/dartz.dart';

class LocationRepositoryImpl extends LocationRepository {
  final LocationRemoteDataSource locationRemoteDataSource;
  final LocationLocalDataSource locationLocalDataSource;

  LocationRepositoryImpl({
    required this.locationRemoteDataSource,
    required this.locationLocalDataSource,
  });
  @override
  Stream<Either<Failure, Location>> getCurrentLocation() async* {
    final cachedLocation = locationLocalDataSource.getCached();

    if (cachedLocation != null) {
      yield Right(cachedLocation);
    }

    try {
      final position = await locationRemoteDataSource.determinePosition();
      if (!_isLocationChanged(position)) return;
      try {
        final freshLocation = await locationRemoteDataSource
            .getCurrentLocation(position);
        await locationLocalDataSource.cache(freshLocation);
        yield Right(freshLocation);
      } on DioException {
        yield Right(
          Location(latitude: position.latitude, longitude: position.longitude),
        );
      }
    } catch (e) {
      if (cachedLocation == null) yield left(Failure.fromException(e));
    }
  }

  bool _isLocationChanged(Position? freshLocation) {
    final cachedLocation = locationLocalDataSource.getCached();
    if (cachedLocation == null) return true;
    if (freshLocation == null) return false;

    double distance = Geolocator.distanceBetween(
      freshLocation.latitude,
      freshLocation.longitude,
      cachedLocation.latitude,
      cachedLocation.longitude,
    );
    return distance >= 20000;
  }
}
