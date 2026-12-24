import 'package:dartz/dartz.dart';

import '../../../../core/errors/failure.dart';
import '../entities/adhkar_category.dart';

abstract class AdhkarRepository {
  Future<Either<Failure, List<AdhkarCategory>>> getAdhkar();
}
