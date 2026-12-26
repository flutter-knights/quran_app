import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/city_country.dart';

abstract class CityRepository {
  Future<Either<Failure, List<CityCountry>>> countries();
}
