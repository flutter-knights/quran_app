import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';

abstract class PrayerTimesRepository {
  Future<Either<Failure, PrayerTimes>> getPrayerTimes(
    Location location, {
    int method = 3,
    int school = 0,
  });

  bool isCurrent(Location location, {int method = 3, int school = 0});

  PrayerTimes? cachedDayFor(DateTime date);

  List<PrayerTimes> cachedDays();

  StaleCause? staleCause(Location location, {int method = 3, int school = 0});

  PlaceName? get timesPlace;

  Future<bool> preCacheMonth({
    required Location location,
    required int year,
    required int month,
    int method = 3,
    int school = 0,
  });

  Future<Either<Failure, Unit>> loadMonth({
    required Location location,
    required int year,
    required int month,
    int method = 3,
    int school = 0,
  });

  Future<PrayerTimes?> getCachedForDate(DateTime date);
}
