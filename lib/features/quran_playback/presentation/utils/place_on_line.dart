import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';

class PlaceOnLine {
  const PlaceOnLine({required this.at, required this.ticks, this.middle});

  factory PlaceOnLine.inSurah(AyahIdentifier ayah) {
    final count = RangeDraft.lastAyahOf(ayah.surah).ayah;
    final step = _step(count);
    double at(int n) => (n - 1) / (count - 1);
    final middle = count ~/ 2 ~/ step * step;
    return PlaceOnLine(
      at: at(ayah.realAyah),
      ticks: [for (var n = step; n < count; n += step) at(n)],
      middle: middle <= 1 ? null : (ayah: middle, at: at(middle)),
    );
  }

  factory PlaceOnLine.inPassage(
    AyahIdentifier ayah,
    AyahIdentifier start,
    AyahIdentifier end,
  ) {
    final count = RangeDraft.countBetween(start, end);
    if (count == 1) return const PlaceOnLine(at: 1, ticks: []);
    final step = _step(count);
    final at = (RangeDraft.countBetween(start, ayah) - 1) / (count - 1);
    return PlaceOnLine(
      at: at.clamp(0, 1),
      ticks: [for (var n = step; n < count - 1; n += step) n / (count - 1)],
    );
  }

  static PlaceOnLine of(PlaybackState state, AyahIdentifier ayah) {
    final (start, end) = (state.rangeStart, state.rangeEnd);
    return state.isRepeating && start != null && end != null
        ? PlaceOnLine.inPassage(ayah, start, end)
        : PlaceOnLine.inSurah(ayah);
  }

  static int _step(int count) => switch (count) {
    <= 12 => 1,
    <= 50 => 5,
    <= 130 => 10,
    _ => 25,
  };

  final double at;
  final List<double> ticks;
  final ({int ayah, double at})? middle;
}
