import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/adhkar_category.dart';
import '../repositories/adhkar_repository.dart';

class GetAdhkar {
  GetAdhkar(this._repository);

  final AdhkarRepository _repository;

  Future<Either<Failure, List<AdhkarCategory>>> call() =>
      _repository.getAdhkar();
}
