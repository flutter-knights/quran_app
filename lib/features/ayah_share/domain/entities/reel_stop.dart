import 'package:quran/quran.dart' as quran;
import 'package:quran_app/features/ayah_share/domain/entities/reel_segment.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

enum ReelNext { measuring, ready, failed }

enum ReelStop {
  none,
  longVideo,
  tenAyat,
  surahEnd,
  tooLong,
  measuring,
  audioFailed,
}

ReelStop reelStop({
  required AyahIdentifier last,
  required int count,
  required Duration total,
  required ReelNext next,
  required Duration nextLength,
}) {
  if (total > reelMaxDuration) return ReelStop.longVideo;
  if (count >= reelMaxAyat) return ReelStop.tenAyat;
  if (last.ayah >= quran.getVerseCount(last.surah)) return ReelStop.surahEnd;
  return switch (next) {
    ReelNext.measuring => ReelStop.measuring,
    ReelNext.failed => ReelStop.audioFailed,
    ReelNext.ready when total + nextLength > reelMaxDuration =>
      ReelStop.tooLong,
    ReelNext.ready => ReelStop.none,
  };
}
