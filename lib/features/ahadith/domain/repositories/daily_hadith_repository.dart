import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith.dart';

abstract class DailyHadithRepository {
  Future<Either<Failure, ({Hadith hadith, String bookSlug})>> getDailyHadith(
    DateTime date,
  );
}
