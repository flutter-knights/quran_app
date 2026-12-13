import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:quran_app/core/constants/prayers_list_constants.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/helper%20functions/time_helpers.dart';
import 'package:quran_app/core/utils/dio_error_handler.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_config_signature.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_times_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/remote/prayer_time_remote_data_source.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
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
  PrayerTimes? cachedDayFor(DateTime now) {
    try {
      return _pickDay(
        now,
        (date) => prayerTimesLocalDataSource.getCached(date: date),
      );
    } catch (_) {
      return null;
    }
  }

  PrayerTimes? _dayIn(List<PrayerTimes> days, DateTime now) =>
      _pickDay(now, (date) {
        final key = formatKey(date: date);
        return days.where((day) => day.key == key).firstOrNull;
      });

  PrayerTimes? _pickDay(
    DateTime now,
    PrayerTimes? Function(DateTime date) find,
  ) {
    final today = find(now);
    if (today == null) return null;
    final ishaTime = today.timings[PrayerName.isha]?.parse24hTime(date: now);
    if (ishaTime != null && now.isAfter(ishaTime)) {
      return find(now.add(const Duration(days: 1))) ?? today;
    }
    return today;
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
    if (cached != null) return Right(cached);
    return _fetchAndCache(
      location,
      signature,
      now,
      method: method,
      school: school,
      replace: replace,
    );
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
      await _locked(() async {
        if (!_isLatest(signature)) return;
        if (replace) {
          await prayerTimesLocalDataSource.replaceAll(days);
          await signatureStore.store(signature);
        } else if (signatureStore.stored == signature) {
          await prayerTimesLocalDataSource.cache(days);
        }
      });
      final day = _dayIn(days, now);
      if (day == null) {
        return left(
          const UnknownFailure(
            'Prayer times unavailable for the requested date.',
          ),
        );
      }
      return Right(day);
    } on DioException catch (e) {
      return left(DioErrorHandler.handle(e));
    } catch (e) {
      return left(UnknownFailure(e.toString()));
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

    final signature = _signature(location, method, school);
    try {
      final prayerTimesList = await prayerTimeRemoteDataSource
          .getPrayerTimesList(
            location,
            year: year,
            month: month,
            method: method,
            school: school,
          );
      return await _locked(() async {
        if (!_isLatest(signature) || signatureStore.stored != signature) {
          return false;
        }
        await prayerTimesLocalDataSource.cache(prayerTimesList);
        return true;
      });
    } catch (e) {
      // Pre-caching is best-effort, but a silent swallow hid real failures
      // (network, parse, permission). Log so the failure is diagnosable.
      debugPrint('[prayer] preCacheMonth($year-$month) failed: $e');
      return false;
    }
  }
}
