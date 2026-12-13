import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/location_issue.dart';

abstract class LocationRepository {
  Stream<Either<Failure, Location>> getCurrentLocation();
  Location? getSaved();
  Future<Either<Failure, Unit>> checkAccess();
  Future<Either<Failure, Location>> refresh({bool allowNameFillIn = false});
  Future<Either<Failure, Unit>> requestAccess();
  Future<Either<Failure, Unit>> openSettingsFor(LocationIssue issue);
}
