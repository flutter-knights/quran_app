import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/data/datasources/local/city_local_data_source.dart';
import 'package:quran_app/features/home/domain/entities/city_country.dart';
import 'package:quran_app/features/home/domain/repositories/city_repository.dart';

class CityRepositoryImpl implements CityRepository {
  CityRepositoryImpl({required this.local});

  final CityLocalDataSource local;

  @override
  Future<Either<Failure, List<CityCountry>>> countries() async {
    try {
      return Right(await local.load());
    } catch (e) {
      return Left(CacheFailure('$e'));
    }
  }
}
