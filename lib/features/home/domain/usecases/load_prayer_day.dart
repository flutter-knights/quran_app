import 'package:dartz/dartz.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/stream_usecase.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_day.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';
import 'package:quran_app/features/home/domain/usecases/resolve_calculation_params.dart';

class LoadPrayerDayParams {
  const LoadPrayerDayParams({
    required this.location,
    required this.method,
    required this.school,
  });

  final Location location;
  final CalculationMethod method;
  final AsrSchool school;
}

class LoadPrayerDay
    extends StreamUseCase<Either<Failure, PrayerDay>, LoadPrayerDayParams> {
  LoadPrayerDay({required this.prayerTimesRepository, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final PrayerTimesRepository prayerTimesRepository;
  final DateTime Function() _now;

  @override
  Stream<Either<Failure, PrayerDay>> call(LoadPrayerDayParams params) async* {
    final location = params.location;
    final resolved = resolveCalculationParams(
      method: params.method,
      school: params.school,
      enCountry: location.enCountry,
    );
    final cause = prayerTimesRepository.staleCause(
      location,
      method: resolved.method,
      school: resolved.school,
    );
    final old = cause == null
        ? null
        : prayerTimesRepository.cachedDayFor(_now());
    final place = prayerTimesRepository.timesPlace;

    PrayerDay stale(PrayerTimes today, {Failure? failure}) => PrayerDay(
      location: location,
      today: today,
      tomorrow: _tomorrow,
      staleCause: cause,
      timesPlace: place,
      failure: failure,
    );

    if (old != null) yield Right(stale(old));
    final result = await prayerTimesRepository.getPrayerTimes(
      location,
      method: resolved.method,
      school: resolved.school,
    );
    yield result.fold(
      (failure) =>
          old == null ? Left(failure) : Right(stale(old, failure: failure)),
      (today) => Right(
        PrayerDay(location: location, today: today, tomorrow: _tomorrow),
      ),
    );
  }

  PrayerTimes? get _tomorrow {
    final now = _now();
    return prayerTimesRepository.cachedDayFor(
      DateTime(now.year, now.month, now.day + 1),
    );
  }
}
