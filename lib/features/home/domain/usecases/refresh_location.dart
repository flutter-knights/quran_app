import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/repositories/location_repository.dart';

class RefreshLocationParams {
  const RefreshLocationParams({
    this.allowNameFillIn = false,
    this.replaceChosen = false,
    this.isWanted,
  });

  final bool allowNameFillIn;
  final bool replaceChosen;
  final bool Function()? isWanted;
}

class RefreshLocation
    extends UseCase<Either<Failure, Location>, RefreshLocationParams> {
  final LocationRepository locationRepository;

  RefreshLocation({required this.locationRepository});

  @override
  Future<Either<Failure, Location>> call(RefreshLocationParams params) =>
      locationRepository.refresh(
        allowNameFillIn: params.allowNameFillIn,
        replaceChosen: params.replaceChosen,
        isWanted: params.isWanted,
      );
}
