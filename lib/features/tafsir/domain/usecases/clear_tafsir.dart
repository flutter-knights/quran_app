import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/tafsir/domain/repositories/tafsir_repository.dart';

class ClearTafsir {
  ClearTafsir(this._repository);

  final TafsirRepository _repository;

  Future<Either<Failure, void>> call() => _repository.clear();
}
