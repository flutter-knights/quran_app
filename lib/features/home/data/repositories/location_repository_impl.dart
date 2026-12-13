import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/home/data/datasources/local/location_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/remote/location_remote_data_source.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/domain/repositories/location_repository.dart';

class LocationRepositoryImpl extends LocationRepository {
  static const _movedMeters = 20000;

  final LocationRemoteDataSource locationRemoteDataSource;
  final LocationLocalDataSource locationLocalDataSource;

  LocationRepositoryImpl({
    required this.locationRemoteDataSource,
    required this.locationLocalDataSource,
  });

  @override
  Location? getSaved() {
    try {
      return locationLocalDataSource.getCached();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Either<Failure, Unit>> checkAccess() =>
      _guard(locationRemoteDataSource.checkAccess);

  @override
  Future<Either<Failure, Unit>> requestAccess() =>
      _guard(locationRemoteDataSource.requestAccess);

  @override
  Future<Either<Failure, Unit>> openSettingsFor(LocationIssue issue) async {
    final opened = await _open(issue).catchError((_) => false);
    if (opened) return const Right(unit);
    return Left(UnknownFailure(PendingS.current.failure_unexpected));
  }

  @override
  Future<Either<Failure, Location>> refresh({
    bool allowNameFillIn = false,
  }) async {
    try {
      await locationRemoteDataSource.checkAccess();
      final position = await locationRemoteDataSource.getPosition();
      await _applySaveRule(position, allowNameFillIn);
      return Right(getSaved()!);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(Failure.fromException(e));
    }
  }

  Future<bool> _open(LocationIssue issue) async => switch (issue) {
    LocationIssue.blocked => await locationRemoteDataSource.openAppSettings(),
    LocationIssue.serviceOff =>
      await locationRemoteDataSource.openLocationSettings(),
    LocationIssue.denied || LocationIssue.unavailable => true,
  };

  Future<void> _applySaveRule(
    geo.Position position,
    bool allowNameFillIn,
  ) async {
    final saved = getSaved();
    final moved =
        saved == null ||
        geo.Geolocator.distanceBetween(
              saved.latitude,
              saved.longitude,
              position.latitude,
              position.longitude,
            ) >=
            _movedMeters;
    if (moved) {
      await _save(position.latitude, position.longitude, saved);
    } else if (allowNameFillIn && !saved.hasCityName) {
      await _fillInNames(saved);
    }
  }

  Future<void> _save(
    double latitude,
    double longitude,
    Location? previous,
  ) async {
    final looked = await _lookUp(latitude, longitude);
    await locationLocalDataSource.cache(
      _merge(latitude, longitude, looked, previous),
    );
  }

  Future<void> _fillInNames(Location saved) async {
    final looked = await _lookUp(saved.latitude, saved.longitude);
    if (looked == null) return;
    await locationLocalDataSource.cache(
      _merge(saved.latitude, saved.longitude, looked, saved),
    );
  }

  Future<Location?> _lookUp(double latitude, double longitude) async {
    try {
      return await locationRemoteDataSource.reverseGeocode(latitude, longitude);
    } catch (_) {
      return null;
    }
  }

  Location _merge(
    double latitude,
    double longitude,
    Location? looked,
    Location? previous,
  ) {
    return Location(
      latitude: latitude,
      longitude: longitude,
      city: looked?.city,
      enCity: looked?.enCity,
      country: _nonEmpty(looked?.country) ?? previous?.country,
      enCountry: _nonEmpty(looked?.enCountry) ?? previous?.enCountry,
    );
  }

  String? _nonEmpty(String? value) {
    if (value == null || value.isEmpty) return null;
    return value;
  }

  Future<Either<Failure, Unit>> _guard(Future<void> Function() action) async {
    try {
      await action();
      return const Right(unit);
    } catch (e) {
      return Left(Failure.fromException(e));
    }
  }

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
        final freshLocation = await locationRemoteDataSource.reverseGeocode(
          position.latitude,
          position.longitude,
        );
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

  bool _isLocationChanged(geo.Position? freshLocation) {
    final cachedLocation = locationLocalDataSource.getCached();
    if (cachedLocation == null) return true;
    if (freshLocation == null) return false;

    double distance = geo.Geolocator.distanceBetween(
      freshLocation.latitude,
      freshLocation.longitude,
      cachedLocation.latitude,
      cachedLocation.longitude,
    );
    return distance >= _movedMeters;
  }
}
