import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/domain/repositories/location_repository.dart';

class RequestLocationAccess extends UseCase<Either<Failure, Unit>, NoParams> {
  final LocationRepository locationRepository;

  RequestLocationAccess({required this.locationRepository});

  @override
  Future<Either<Failure, Unit>> call(NoParams params) =>
      locationRepository.requestAccess();
}
