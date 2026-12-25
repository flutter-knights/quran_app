import 'package:dartz/dartz.dart';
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

  int _choices = 0;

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
    bool replaceChosen = false,
    bool Function()? isWanted,
  }) async {
    final saved = getSaved();
    if (saved != null && saved.byHand && !replaceChosen) return Right(saved);
    final choices = _choices;
    try {
      await locationRemoteDataSource.checkAccess();
      final position = await _position(asked: replaceChosen);
      await _applySaveRule(
        position,
        allowNameFillIn,
        () => choices == _choices && (isWanted?.call() ?? true),
      );
      return Right(getSaved()!);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(Failure.fromException(e));
    }
  }

  @override
  Future<Either<Failure, Location>> choose(Location city) async {
    _choices++;
    try {
      await locationLocalDataSource.cache(city);
      return Right(city);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    }
  }

  Future<geo.Position> _position({required bool asked}) async {
    final refused = locationLocalDataSource.accuracyRefused;
    if (refused && !asked) {
      return locationRemoteDataSource.getPosition(ownOnly: true);
    }
    try {
      final position = await locationRemoteDataSource.getPosition();
      if (refused) {
        await locationLocalDataSource.markAccuracyRefused(refused: false);
      }
      return position;
    } on LocationServiceDisabledException {
      await locationRemoteDataSource.checkAccess();
      await locationLocalDataSource.markAccuracyRefused();
      return locationRemoteDataSource.getPosition(ownOnly: true);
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
    bool Function() stillWanted,
  ) async {
    if (!stillWanted()) return;
    final saved = getSaved();
    final moved =
        saved == null ||
        saved.byHand ||
        geo.Geolocator.distanceBetween(
              saved.latitude,
              saved.longitude,
              position.latitude,
              position.longitude,
            ) >=
            _movedMeters;
    if (moved) {
      await _save(
        position.latitude,
        position.longitude,
        saved?.byHand ?? false ? null : saved,
        stillWanted,
      );
    } else if (allowNameFillIn && !saved.hasCityName) {
      await _fillInNames(saved, stillWanted);
    }
  }

  Future<void> _save(
    double latitude,
    double longitude,
    Location? previous,
    bool Function() stillWanted,
  ) async {
    final looked = await _lookUp(latitude, longitude);
    if (!stillWanted()) return;
    await locationLocalDataSource.cache(
      _merge(latitude, longitude, looked, previous),
    );
  }

  Future<void> _fillInNames(Location saved, bool Function() stillWanted) async {
    final looked = await _lookUp(saved.latitude, saved.longitude);
    if (looked == null || !stillWanted()) return;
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
}
