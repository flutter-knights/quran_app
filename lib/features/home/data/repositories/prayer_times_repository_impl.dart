import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/utils/dio_error_handler.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_config_signature.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_times_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/remote/prayer_time_remote_data_source.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';

class PrayerTimesRepositoryImpl extends PrayerTimesRepository {
  final PrayerTimeRemoteDataSource prayerTimeRemoteDataSource;
  final PrayerTimesLocalDataSource prayerTimesLocalDataSource;
  final PrayerConfigSignatureStore signatureStore;

  PrayerTimesRepositoryImpl({
    required this.prayerTimeRemoteDataSource,
    required this.prayerTimesLocalDataSource,
    required this.signatureStore,
  });

  String? _latestRequested;
  Future<void> _writes = Future.value();

  Future<T> _locked<T>(Future<T> Function() body) {
    final result = _writes.then((_) => body());
    _writes = result.then((_) {}, onError: (_) {});
    return result;
  }

  bool _isLatest(String signature) =>
      _latestRequested == null || _latestRequested == signature;

  String _signature(Location location, int method, int school) =>
      buildPrayerConfigSignature(
        latitude: location.latitude,
        longitude: location.longitude,
        method: method,
        school: school,
      );

  @override
  bool isCurrent(Location location, {int method = 3, int school = 0}) {
    try {
      return signatureStore.stored == _signature(location, method, school);
    } catch (_) {
      return false;
    }
  }

  @override
  PrayerTimes? cachedDayFor(DateTime date) {
    try {
      return prayerTimesLocalDataSource.getCached(date: date);
    } catch (_) {
      return null;
    }
  }

  @override
  List<PrayerTimes> cachedDays() {
    try {
      return prayerTimesLocalDataSource.getAll();
    } catch (_) {
      return const [];
    }
  }

  @override
  StaleCause? staleCause(Location location, {int method = 3, int school = 0}) {
    if (isCurrent(location, method: method, school: school)) return null;
    final parts = _stored?.split('_');
    if (parts == null || parts.length != 4) return StaleCause.place;
    final wanted = _signature(location, method, school).split('_');
    return parts[0] == wanted[0] && parts[1] == wanted[1]
        ? StaleCause.method
        : StaleCause.place;
  }

  String? get _stored {
    try {
      return signatureStore.stored;
    } catch (_) {
      return null;
    }
  }

  @override
  PlaceName? get timesPlace {
    try {
      return signatureStore.place;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Either<Failure, PrayerTimes>> getPrayerTimes(
    Location location, {
    int method = 3,
    int school = 0,
  }) async {
    final now = DateTime.now();
    final signature = _signature(location, method, school);
    _latestRequested = signature;
    final replace = signatureStore.stored != signature;
    final cached = replace ? null : cachedDayFor(now);
    if (cached != null) {
      await _rememberPlace(signature, location.name);
      return Right(cached);
    }
    return _fetchAndCache(
      location,
      signature,
      now,
      method: method,
      school: school,
      replace: replace,
    );
  }

  Future<void> _rememberPlace(String signature, PlaceName? place) async {
    if (place == null || place == timesPlace) return;
    try {
      await signatureStore.store(signature, place: place);
    } catch (_) {}
  }

  Future<Either<Failure, PrayerTimes>> _fetchAndCache(
    Location location,
    String signature,
    DateTime now, {
    required int method,
    required int school,
    required bool replace,
  }) async {
    try {
      final days = await prayerTimeRemoteDataSource.getPrayerTimesList(
        location,
        method: method,
        school: school,
      );
      try {
        await _locked(() async {
          if (!_isLatest(signature)) return;
          if (replace) {
            await prayerTimesLocalDataSource.replaceAll(days);
            await signatureStore.store(signature, place: location.name);
          } else if (signatureStore.stored == signature) {
            await prayerTimesLocalDataSource.cache(days);
          }
        });
      } catch (_) {
        if (replace && _stored != null) rethrow;
      }
      final key = formatKey(date: now);
      final day = days.where((day) => day.key == key).firstOrNull;
      if (day == null) {
        return left(UnknownFailure(PendingS.current.failure_unexpected));
      }
      return Right(day);
    } catch (e) {
      return left(Failure.fromException(e));
    }
  }

  @override
  Future<PrayerTimes?> getCachedForDate(DateTime date) async {
    return prayerTimesLocalDataSource.getCached(date: date);
  }

  @override
  Future<bool> preCacheMonth({
    required Location location,
    required int year,
    required int month,
    int method = 3,
    int school = 0,
  }) async {
    if (!isCurrent(location, method: method, school: school)) return false;
    if (prayerTimesLocalDataSource.isMonthCached(year, month)) return false;
    final result = await loadMonth(
      location: location,
      year: year,
      month: month,
      method: method,
      school: school,
    );
    return result.isRight();
  }

  @override
  Future<Either<Failure, Unit>> loadMonth({
    required Location location,
    required int year,
    required int month,
    int method = 3,
    int school = 0,
  }) async {
    final signature = _signature(location, method, school);
    try {
      final days = await prayerTimeRemoteDataSource.getPrayerTimesList(
        location,
        year: year,
        month: month,
        method: method,
        school: school,
      );
      final written = await _locked(() async {
        if (!_isLatest(signature) || signatureStore.stored != signature) {
          return false;
        }
        await prayerTimesLocalDataSource.cache(days);
        return true;
      });
      return written
          ? const Right(unit)
          : const Left(UnknownFailure('The location or method changed.'));
    } on DioException catch (e) {
      return Left(DioErrorHandler.handle(e));
    } catch (e) {
      debugPrint('[prayer] loadMonth($year-$month) failed: $e');
      return Left(UnknownFailure('$e'));
    }
  }
}
