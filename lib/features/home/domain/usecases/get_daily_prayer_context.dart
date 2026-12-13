import 'package:dartz/dartz.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/stream_usecase.dart';
import 'package:quran_app/features/home/domain/entities/daily_prayer_context.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';
import 'package:quran_app/features/home/domain/usecases/resolve_calculation_params.dart';

class GetDailyPrayerContextParams {
  const GetDailyPrayerContextParams({
    required this.location,
    required this.method,
    required this.school,
  });
  final Location location;
  final CalculationMethod method;
  final AsrSchool school;
}

class GetDailyPrayerContext
    extends
        StreamUseCase<
          Either<Failure, DailyPrayerContext>,
          GetDailyPrayerContextParams
        > {
  GetDailyPrayerContext({
    required this.prayerTimesRepository,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final PrayerTimesRepository prayerTimesRepository;
  final DateTime Function() _now;

  @override
  Stream<Either<Failure, DailyPrayerContext>> call(
    GetDailyPrayerContextParams params,
  ) async* {
    final location = params.location;
    final resolved = resolveCalculationParams(
      method: params.method,
      school: params.school,
      enCountry: location.enCountry,
    );
    final cachedDay =
        prayerTimesRepository.isCurrent(
          location,
          method: resolved.method,
          school: resolved.school,
        )
        ? null
        : prayerTimesRepository.cachedDayFor(_now());
    if (cachedDay != null) {
      yield Right(_contextFor(location, cachedDay, stale: true));
    }
    final result = await prayerTimesRepository.getPrayerTimes(
      location,
      method: resolved.method,
      school: resolved.school,
    );
    if (cachedDay != null && result.isLeft()) return;
    yield result.map((prayerTimes) => _contextFor(location, prayerTimes));
  }

  DailyPrayerContext _contextFor(
    Location location,
    PrayerTimes prayerTimes, {
    bool stale = false,
  }) => DailyPrayerContext(
    location: location,
    prayerTimes: prayerTimes,
    date: prayerTimes.date.gregorianDate,
    stale: stale,
  );
}
