import 'dart:math' as math;
import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:quran/quran.dart' as quran;

import '../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../domain/entities/ayah_bound_entity.dart';
import '../../domain/entities/normalized_rect.dart';
import 'page_crop.dart';

const _pageWidth = 1536.0;
const _pageHeight = 2795.0;
const mushafPageWidth = _pageWidth;
const mushafRenderAspect = 1.82;
const mushafPageSize = Size(_pageWidth, _pageHeight);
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

enum PlaybackScope { none, surahEnd, pageEnd }

PlaybackScope playbackScope(AyahIdentifier? start, AyahIdentifier? end) {
  if (start == null || end == null) return PlaybackScope.none;
  if (start.surah == end.surah && end.ayah == quran.getVerseCount(end.surah)) {
    return PlaybackScope.surahEnd;
  }
  final last = quran
      .getPageData(quran.getPageNumber(end.surah, end.ayah))
      .lastWhere((e) => (e['end'] as int) > 0);
  return last['surah'] == end.surah && last['end'] == end.ayah
      ? PlaybackScope.pageEnd
      : PlaybackScope.none;
}

double? lineBottomOf(List<AyahBoundEntity> ayahs, AyahIdentifier? ayah) {
  if (ayah == null) return null;
  for (final b in ayahs) {
    if (b.ayah == ayah && b.lines.isNotEmpty) {
      return b.lines.map((l) => l.y + l.h).reduce(math.max);
    }
  }
  return null;
}

NormalizedRect? firstLineOf(List<AyahBoundEntity> ayahs, AyahIdentifier ayah) {
  for (final b in ayahs) {
    if (b.ayah == ayah && b.lines.isNotEmpty) return b.lines.first;
  }
  return null;
}

double? firstLineBottomOf(List<AyahBoundEntity> ayahs, AyahIdentifier ayah) {
  final line = firstLineOf(ayahs, ayah);
  return line == null ? null : line.y + line.h;
}

double? pageTextLeftOf(List<AyahBoundEntity> ayahs) {
  final lefts = [
    for (final b in ayahs)
      for (final l in b.lines) l.x,
  ];
  return lefts.isEmpty ? null : lefts.reduce(math.min);
}

double? pageBottomOf(List<AyahBoundEntity> ayahs) {
  final bottoms = [
    for (final b in ayahs)
      for (final l in b.lines) l.y + l.h,
  ];
  return bottoms.isEmpty ? null : bottoms.reduce(math.max);
}

double? pageTopOf(List<AyahBoundEntity> ayahs) {
  final tops = [
    for (final b in ayahs)
      for (final l in b.lines) l.y,
  ];
  return tops.isEmpty ? null : tops.reduce(math.min);
}

double pageHeadroom({required Size area, required double pageTop}) {
  const crop = PageCrop.window;
  final boxHeight = crop.boxHeightIn(area);
  return (area.height - boxHeight) / 2 + crop.toBoxY(pageTop, boxHeight);
}

const studySheetFraction = 0.62;

const pageFooterHeight = 32.0;

double aboveFooter(double covered) => math.max(0, covered - pageFooterHeight);

double studyFraction(double height) => height < 500 ? 1 : studySheetFraction;

double studyCover(double readingHeight) {
  final height = readingHeight + pageFooterHeight;
  return aboveFooter(height * studyFraction(height));
}

double leafSlide({
  required Size area,
  required double lineBottom,
  required double overlay,
}) {
  const crop = PageCrop.window;
  final boxHeight = crop.boxHeightIn(area);
  final bottom =
      (area.height - boxHeight) / 2 + crop.toBoxY(lineBottom, boxHeight);
  return (bottom - (area.height - overlay)).clamp(0.0, overlay);
}

({double slide, double scale}) pageFit({
  required Size area,
  required double pageTop,
  required double pageBottom,
  required double cover,
}) {
  const crop = PageCrop.window;
  final boxHeight = crop.boxHeightIn(area);
  final offset = (area.height - boxHeight) / 2;
  final top = offset + crop.toBoxY(pageTop, boxHeight);
  final bottom = offset + crop.toBoxY(pageBottom, boxHeight);
  final limit = area.height - cover;
  if (bottom <= limit) return (slide: 0, scale: 1);
  if (bottom - top <= limit) return (slide: bottom - limit, scale: 1);
  final scale = limit / (bottom - top);
  return (slide: scale * top, scale: scale);
}

sealed class ReaderNotice extends Equatable {
  const ReaderNotice();
}

final class ReturnToPageNotice extends ReaderNotice {
  const ReturnToPageNotice(this.page);

  final int page;

  @override
  List<Object?> get props => [page];
}

final class DownloadHintNotice extends ReaderNotice {
  const DownloadHintNotice(this.surah);

  final int surah;

  @override
  List<Object?> get props => [surah];
}

final class TapHintNotice extends ReaderNotice {
  const TapHintNotice();

  @override
  List<Object?> get props => [];
}

ReaderNotice? readerNotice({
  int? jumpFrom,
  int? downloadHintSurah,
  required bool hintSeen,
  bool audioError = false,
}) {
  if (jumpFrom != null) return ReturnToPageNotice(jumpFrom);
  if (downloadHintSurah != null && !audioError) {
    return DownloadHintNotice(downloadHintSurah);
  }
  return hintSeen ? null : const TapHintNotice();
}
