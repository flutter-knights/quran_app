import 'dart:math' as math;
import 'dart:ui';

import 'package:quran/quran.dart' as quran;

import '../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../domain/entities/ayah_bound_entity.dart';
import '../../domain/entities/normalized_rect.dart';
import 'mushaf_grid.dart';

const _pageWidth = 1536.0;
const _pageHeight = 2795.0;
const mushafPageWidth = _pageWidth;
const mushafRenderAspect = 1.82;
const mushafPageSize = Size(_pageWidth, _pageHeight);
const mushafLinesPerPage = 15;
const mushafPageAspect = _pageWidth / _pageHeight;

({AyahIdentifier start, AyahIdentifier end})? listenRange({
  AyahIdentifier? selected,
  required List<AyahBoundEntity> ayahs,
}) {
  final AyahIdentifier start;
  if (selected != null) {
    start = AyahIdentifier(surah: selected.surah, ayah: selected.realAyah);
  } else {
    final real = ayahs.where((b) => b.ayah.ayah > 0);
    if (real.isEmpty) return null;
    start = real.first.ayah;
  }
  return (
    start: start,
    end: AyahIdentifier(
      surah: start.surah,
      ayah: quran.getVerseCount(start.surah),
    ),
  );
}

AyahIdentifier? adjacentAyah(AyahIdentifier ayah, int delta) {
  assert(delta == 1 || delta == -1);
  final next = ayah.realAyah + delta;
  if (next >= 1 && next <= quran.getVerseCount(ayah.surah)) {
    return AyahIdentifier(surah: ayah.surah, ayah: next);
  }
  final surah = ayah.surah + (delta > 0 ? 1 : -1);
  if (surah < 1 || surah > 114) return null;
  return AyahIdentifier(
    surah: surah,
    ayah: delta > 0 ? 1 : quran.getVerseCount(surah),
  );
}

NormalizedRect? firstLineOf(List<AyahBoundEntity> ayahs, AyahIdentifier ayah) {
  for (final b in ayahs) {
    if (b.ayah == ayah && b.lines.isNotEmpty) return b.lines.first;
  }
  return null;
}

({int first, int last})? gridSpanOf(
  List<AyahBoundEntity> ayahs,
  AyahIdentifier ayah,
) {
  for (final b in ayahs) {
    if (b.ayah != ayah || b.lines.isEmpty) continue;
    final lines = [for (final l in b.lines) gridLineOf(l).clamp(0, 14)];
    return (first: lines.first, last: lines.last);
  }
  return null;
}

int slideLines({required int first, required int last, required int covered}) {
  final hidden = last - (mushafLinesPerPage - covered) + 1;
  return hidden <= 0 ? 0 : hidden.clamp(0, first);
}

List<({int surah, int line})> surahTitles(
  int page,
  List<AyahBoundEntity> ayahs,
) {
  if (ayahs.isEmpty) return const [];
  bool starts(int surah) =>
      ayahs.any((b) => b.ayah.surah == surah && b.ayah.ayah == 1);
  final titles = [
    for (final part in quran.getPageData(page))
      if (part['start'] == 1 && starts(part['surah'] as int))
        (
          surah: part['surah'] as int,
          line: headerSlot(
            surah: part['surah'] as int,
            startPage: page,
            startPageBounds: ayahs,
          ).line,
        ),
  ]..removeWhere((t) => t.line == 14);
  if (page < 604) {
    final next = quran.getPageData(page + 1).first;
    final last = [
      for (final b in ayahs) ...b.lines.map(gridLineOf),
    ].reduce(math.max);
    if (next['start'] == 1 && last == 13) {
      titles.add((surah: next['surah'] as int, line: 14));
    }
  }
  return titles;
}
