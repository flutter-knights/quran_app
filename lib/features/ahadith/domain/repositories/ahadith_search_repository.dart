import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_matches.dart';

abstract class AhadithSearchRepository {
  Future<Either<Failure, HadithMatches>> searchBook({
    required String bookSlug,
    required String query,
    HadithStatus? grade,
    int? kitabId,
    int page = 1,
    List<String> words = const [],
  });

  void dispose();
}
