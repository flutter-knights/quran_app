import '../../../domain/entities/ayah_identifier.dart';
import '../../../domain/services/aya_sequence_service.dart';
import 'playback_state.dart';

enum PlaybackStepKind { repeatAyah, advance, restartRange, stop }

class PlaybackStep {
  const PlaybackStep(
    this.kind, {
    this.ayah,
    this.nextPlayCount = 1,
    this.nextPass = 1,
  });

  final PlaybackStepKind kind;
  final AyahIdentifier? ayah;
  final int nextPlayCount;
  final int nextPass;
}

PlaybackStep nextPlaybackStep(PlaybackState s, AyahSequenceService seq) {
  final current = s.currentAyah;
  if (current == null) return const PlaybackStep(PlaybackStepKind.stop);

  if (s.endless == RepeatTarget.eachAyah ||
      s.currentAyahPlayCount < s.eachAyahRepeat) {
    return PlaybackStep(
      PlaybackStepKind.repeatAyah,
      ayah: current,
      nextPlayCount: s.currentAyahPlayCount + 1,
      nextPass: s.currentRangePass,
    );
  }

  final next = seq.getNextAyah(
    current: current,
    endSurah: s.rangeEnd?.surah,
    endAyah: s.rangeEnd?.ayah,
  );
  if (next != null) {
    return PlaybackStep(
      PlaybackStepKind.advance,
      ayah: next,
      nextPass: s.currentRangePass,
    );
  }

  if (s.endless == RepeatTarget.range || s.currentRangePass < s.rangeRepeat) {
    return PlaybackStep(
      PlaybackStepKind.restartRange,
      ayah: s.rangeStart ?? current,
      nextPass: s.currentRangePass + 1,
    );
  }

  return const PlaybackStep(PlaybackStepKind.stop);
}
