import '../../../quran_playback/presentation/cubit/playback/playback_state.dart';

int? nextFollowAction({
  required bool followPlayback,
  required int currentPage,
  required int? playingPage,
}) {
  if (!followPlayback || playingPage == null || playingPage == currentPage) {
    return null;
  }
  return playingPage;
}

bool followAfterManualTurn({
  required bool followPlayback,
  required int newPage,
  required int? playingPage,
}) {
  if (playingPage == null) return followPlayback;
  return newPage == playingPage;
}

bool startsRecitation(PlaybackState before, PlaybackState now) {
  if (!before.isActive || !now.isActive) return now.isActive;
  final newRange =
      (before.rangeStart, before.rangeEnd) != (now.rangeStart, now.rangeEnd);
  return now.isLoading &&
      now.requestedAyah == now.rangeStart &&
      (newRange ||
          !before.isLoading && before.requestedAyah != now.requestedAyah);
}
