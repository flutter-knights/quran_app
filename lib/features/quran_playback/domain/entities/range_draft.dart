import 'package:equatable/equatable.dart';
import 'package:quran/quran.dart' as quran;

import '../services/playback_range_validator.dart';
import 'ayah_identifier.dart';
import 'repeat_pause.dart';

enum RepeatTarget { eachAyah, range }

class RangeDraft extends Equatable {
  const RangeDraft({
    required this.start,
    required this.end,
    this.eachAyah = 1,
    this.passage = 1,
    this.endless,
    this.pause = RepeatPause.none,
  });

  final AyahIdentifier start;
  final AyahIdentifier end;
  final int eachAyah;
  final int passage;
  final RepeatTarget? endless;
  final RepeatPause pause;

  bool get crossesSurahs => start.surah != end.surah;

  bool get isWholeSurah =>
      !crossesSurahs &&
      start.realAyah == 1 &&
      end.ayah == quran.getVerseCount(end.surah);

  bool get isPlain =>
      eachAyah == 1 &&
      passage == 1 &&
      endless == null &&
      pause == RepeatPause.none;

  bool contains(AyahIdentifier ayah) =>
      ayah.compareTo(start) >= 0 && ayah.compareTo(end) <= 0;

  int get ayahCount => countBetween(start, end);

  int? get total => endless == null ? ayahCount * eachAyah * passage : null;

  RangeDraft withStart(int ayah) {
    final from = PlaybackRangeValidator.clampFrom(
      surah: start.surah,
      value: ayah,
    );
    return copyWith(
      start: AyahIdentifier(surah: start.surah, ayah: from),
      end: !crossesSurahs && end.ayah < from
          ? AyahIdentifier(surah: end.surah, ayah: from)
          : end,
    );
  }

  RangeDraft withEnd(int ayah) => copyWith(
    end: AyahIdentifier(
      surah: end.surah,
      ayah: PlaybackRangeValidator.clampTo(
        surah: end.surah,
        from: crossesSurahs ? 1 : start.realAyah,
        value: ayah,
      ),
    ),
  );

  RangeDraft touch(AyahIdentifier ayah) {
    if (crossesSurahs) return copyWith(start: ayah, end: ayah);
    if (ayah.surah != start.surah) {
      return ayah.surah < start.surah ? withStart(1) : wholeSurah(from: start);
    }
    final at = ayah.realAyah;
    final nearStart =
        at < start.realAyah || at - start.realAyah < end.ayah - at;
    return nearStart ? withStart(at) : withEnd(at);
  }

  RangeDraft wholeSurah({AyahIdentifier? from}) => copyWith(
    start: from ?? AyahIdentifier(surah: start.surah, ayah: 1),
    end: lastAyahOf(start.surah),
  );

  RangeDraft wholePage(int page) {
    final (first, last) = pageEnds(page);
    return copyWith(start: first, end: last);
  }

  RangeDraft withEndless(RepeatTarget? target) => RangeDraft(
    start: start,
    end: end,
    eachAyah: eachAyah,
    passage: passage,
    endless: target,
    pause: pause,
  );

  RangeDraft copyWith({
    AyahIdentifier? start,
    AyahIdentifier? end,
    int? eachAyah,
    int? passage,
    RepeatPause? pause,
  }) => RangeDraft(
    start: start ?? this.start,
    end: end ?? this.end,
    eachAyah: PlaybackRangeValidator.clampRepeat(eachAyah ?? this.eachAyah),
    passage: PlaybackRangeValidator.clampRepeat(passage ?? this.passage),
    endless: endless,
    pause: pause ?? this.pause,
  );

  static AyahIdentifier lastAyahOf(int surah) =>
      AyahIdentifier(surah: surah, ayah: quran.getVerseCount(surah));

  static (AyahIdentifier, AyahIdentifier) pageEnds(int page) {
    final parts = [
      for (final part in quran.getPageData(page).cast<Map>())
        if (part['end'] > 0) part,
    ];
    return (
      AyahIdentifier(surah: parts.first['surah'], ayah: parts.first['start']),
      AyahIdentifier(surah: parts.last['surah'], ayah: parts.last['end']),
    );
  }

  static bool isPage(AyahIdentifier start, AyahIdentifier end) =>
      pageEnds(quran.getPageNumber(start.surah, start.realAyah)) ==
      (start, end);

  static int countBetween(AyahIdentifier from, AyahIdentifier to) {
    var count = to.realAyah - from.realAyah + 1;
    for (var s = from.surah; s < to.surah; s++) {
      count += quran.getVerseCount(s);
    }
    return count;
  }

  @override
  List<Object?> get props => [start, end, eachAyah, passage, endless, pause];
}
