import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/repositories/location_repository.dart';

class ChooseCity extends UseCase<Either<Failure, Location>, Location> {
  ChooseCity({required this.locationRepository});

  final LocationRepository locationRepository;

  @override
  Future<Either<Failure, Location>> call(Location params) =>
      locationRepository.choose(params);
}
