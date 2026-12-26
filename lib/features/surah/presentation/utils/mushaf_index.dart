import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/services/quran_meta_service.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

const quartersPerJuz = 8;

typedef Quarter = ({AyahIdentifier start, int page});

abstract final class MushafIndex {
  static final List<Quarter> quarters = [
    for (final [surah, ayah] in QuranMetaServiceImpl.rubBoundaries)
      (
        start: AyahIdentifier(surah: surah, ayah: ayah),
        page: quran.getPageNumber(surah, ayah),
      ),
  ];

  static Quarter juzStart(int juz) => quarters[(juz - 1) * quartersPerJuz];

  static AyahIdentifier juzEnd(int juz) => juz == 30
      ? const AyahIdentifier(surah: 114, ayah: 6)
      : adjacentAyah(juzStart(juz + 1).start, -1)!;

  static final juzPages = [for (var j = 1; j <= 30; j++) juzStart(j).page];

  static int quarterOf(AyahIdentifier ayah) =>
      quarters.lastIndexWhere((q) => q.start.compareTo(ayah) <= 0);

  static int juzOf(AyahIdentifier ayah) =>
      quarterOf(ayah) ~/ quartersPerJuz + 1;

  static int surahOn(int page) => RangeDraft.pageEnds(page).$1.surah;

  static int juzOn(int page) => juzPages.lastIndexWhere((p) => p <= page) + 1;
}
