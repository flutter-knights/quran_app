import 'package:dartz/dartz.dart';
import 'package:quran_app/core/constants/calculation_method.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';
import 'package:quran_app/features/home/domain/usecases/resolve_calculation_params.dart';

class LoadPrayerMonthParams {
  const LoadPrayerMonthParams({
    required this.month,
    required this.location,
    required this.method,
    required this.school,
  });

  final DateTime month;
  final Location location;
  final CalculationMethod method;
  final AsrSchool school;
}

class LoadPrayerMonth
    extends UseCase<Either<Failure, Unit>, LoadPrayerMonthParams> {
  LoadPrayerMonth({required this.prayerTimesRepository});

  final PrayerTimesRepository prayerTimesRepository;

  @override
  Future<Either<Failure, Unit>> call(LoadPrayerMonthParams params) {
    final resolved = resolveCalculationParams(
      method: params.method,
      school: params.school,
      enCountry: params.location.enCountry,
    );
    return prayerTimesRepository.loadMonth(
      location: params.location,
      year: params.month.year,
      month: params.month.month,
      method: resolved.method,
      school: resolved.school,
    );
  }
}
