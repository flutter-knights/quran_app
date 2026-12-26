import 'package:dartz/dartz.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/ayah_share/domain/entities/share_card_content.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/services/quran_page_service.dart';
import 'package:quran_app/features/surah/domain/usecases/get_mushaf_page.dart';

class GetShareCardContent {
  GetShareCardContent({
    required GetMushafPage getMushafPage,
    required QuranPageService pageService,
  }) : _getMushafPage = getMushafPage,
       _pageService = pageService;

  final GetMushafPage _getMushafPage;
  final QuranPageService _pageService;

  Future<Either<Failure, ShareCardContent>> call(AyahIdentifier ayah) async {
    final page = _pageService.getPageForAyah(ayah.surah, ayah.ayah);
    final result = await _getMushafPage(page);
    return result.flatMap(
      (entity) => entity.ayahs.any((bound) => bound.ayah == ayah)
          ? Right(
              ShareCardContent(
                ayah: ayah,
                page: page,
                pageBounds: entity.ayahs,
              ),
            )
          : Left(NotFoundFailure('${ayah.surah}:${ayah.ayah}')),
    );
  }
}
