import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';

class CheckHadithSource {
  CheckHadithSource(this._repository);
  final AhadithRepository _repository;

  Future<bool> call() => _repository.isSourceReachable();
}
