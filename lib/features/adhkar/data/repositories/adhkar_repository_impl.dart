import 'dart:convert';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/adhkar_category.dart';
import '../../domain/repositories/adhkar_repository.dart';
import '../datasources/adhkar_local_data_source.dart';
import '../models/adhkar_category_model.dart';

class AdhkarRepositoryImpl implements AdhkarRepository {
  AdhkarRepositoryImpl(this._local);

  final AdhkarLocalDataSource _local;

  @override
  Future<Either<Failure, List<AdhkarCategory>>> getAdhkar() async {
    try {
      final json = jsonDecode(await _local.readAdhkar()) as Map;
      return Right([
        for (final category in json['categories'] as List)
          AdhkarCategoryModel.fromJson(category as Map<String, dynamic>),
      ]);
    } catch (e) {
      return Left(Failure.fromException(e));
    }
  }
}
