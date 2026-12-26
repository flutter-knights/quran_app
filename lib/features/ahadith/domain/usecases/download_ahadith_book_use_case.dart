import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/core/usecases/stream_usecase.dart';
import 'package:quran_app/features/ahadith/domain/entities/download_progress.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';

class DownloadAhadithBookUseCase
    extends StreamUseCase<Either<Failure, DownloadProgress>, String> {
  DownloadAhadithBookUseCase({required this.ahadithRepository});
  final AhadithRepository ahadithRepository;

  @override
  Stream<Either<Failure, DownloadProgress>> call(String bookSlug) =>
      ahadithRepository.downloadBook(bookSlug);
}
