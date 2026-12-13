import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/usecase.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';
import 'package:quran_app/features/home/domain/repositories/location_repository.dart';

class OpenLocationSettingsFor
    extends UseCase<Either<Failure, Unit>, LocationIssue> {
  final LocationRepository locationRepository;

  OpenLocationSettingsFor({required this.locationRepository});

  @override
  Future<Either<Failure, Unit>> call(LocationIssue params) =>
      locationRepository.openSettingsFor(params);
}
