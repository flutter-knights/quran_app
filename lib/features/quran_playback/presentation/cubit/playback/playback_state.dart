import 'package:equatable/equatable.dart';

import '../../../domain/entities/ayah_identifier.dart';
import '../../../domain/entities/pause_cause.dart';
import '../../../domain/entities/playback_failure.dart';
import '../../../domain/entities/range_draft.dart';
import '../../../domain/entities/reciter.dart';
import '../../../domain/entities/repeat_pause.dart';
import '../../../domain/entities/sleep_timer.dart';

export '../../../domain/entities/range_draft.dart' show RepeatTarget;

class PlaybackState extends Equatable {
  final AyahIdentifier? currentAyah;
  final bool isPlaying;
  final bool isPaused;
  final bool isAutoPlaying;
  final bool isLoading;
  final bool isPlayingBasmala;
  final String? error;
  final PlaybackFailure? failure;
  final AyahIdentifier? requestedAyah;
  final AyahIdentifier? failedNext;
  final Reciter reciter;
  final double speed;
  final AyahIdentifier? rangeStart;
  final AyahIdentifier? rangeEnd;
  final bool openStart;
  final int eachAyahRepeat;
  final int rangeRepeat;
  final bool infiniteRepeat;
  final RepeatTarget infiniteTarget;
  final RepeatPause repeatPause;
  final int currentAyahPlayCount;
  final int currentRangePass;
  final bool playedFromNetwork;
  final bool isWaiting;
  final bool isSlow;
  final bool isRepeatPause;
  final PauseCause? pauseCause;
  final SleepTimer? sleepTimer;
  final DateTime? sleepAt;

  const PlaybackState({
    this.currentAyah,
    this.isPlaying = false,
    this.isPaused = false,
    this.isAutoPlaying = false,
    this.isLoading = false,
    this.isPlayingBasmala = false,
    this.error,
    this.failure,
    this.requestedAyah,
    this.failedNext,
    this.reciter = Reciter.alafasy,
    this.speed = 1.0,
    this.rangeStart,
    this.rangeEnd,
    this.openStart = false,
    this.eachAyahRepeat = 1,
    this.rangeRepeat = 1,
    this.infiniteRepeat = false,
    this.infiniteTarget = RepeatTarget.range,
    this.repeatPause = RepeatPause.none,
    this.currentAyahPlayCount = 1,
    this.currentRangePass = 1,
    this.playedFromNetwork = false,
    this.isWaiting = false,
    this.isSlow = false,
    this.isRepeatPause = false,
    this.pauseCause,
    this.sleepTimer,
    this.sleepAt,
  });

  AyahIdentifier? get skipOrigin => requestedAyah ?? currentAyah;

  AyahIdentifier? get nowPlaying => currentAyah ?? requestedAyah;

  bool get isActive => nowPlaying != null;

  AyahIdentifier? get displayedAyah =>
      isWaiting || error != null ? skipOrigin : nowPlaying;

  bool get isSounding =>
      isPlaying &&
      currentAyah != null &&
      error == null &&
      !isWaiting &&
      !isRepeatPause;

  bool get canPause => (isPlaying || isLoading) && !isPaused;

  RepeatTarget? get endless => infiniteRepeat ? infiniteTarget : null;

  bool get isRepeating =>
      eachAyahRepeat > 1 || rangeRepeat > 1 || infiniteRepeat;

  bool get canSkipNext {
    final at = skipOrigin;
    if (at == null) return false;
    return rangeEnd == null
        ? at != const AyahIdentifier(surah: 114, ayah: 6)
        : at.compareTo(rangeEnd!) < 0;
  }

  bool get canSkipPrevious {
    final at = skipOrigin;
    if (at == null) return false;
    return rangeStart == null || openStart
        ? at != const AyahIdentifier(surah: 1, ayah: 1)
        : at.compareTo(rangeStart!) > 0;
  }

  bool get reachesSurahEnd {
    if (endless == RepeatTarget.eachAyah) return false;
    final end = rangeEnd;
    if (end == null) return true;
    if (end == RangeDraft.lastAyahOf(end.surah)) return true;
    final playsAgain =
        endless == RepeatTarget.range || currentRangePass < rangeRepeat;
    final from = playsAgain ? rangeStart : skipOrigin ?? rangeStart;
    return from != null && from.surah < end.surah;
  }

  RangeDraft draft({AyahIdentifier? from, AyahIdentifier? to}) {
    final start =
        rangeStart ??
        from ??
        nowPlaying ??
        const AyahIdentifier(surah: 1, ayah: 1);
    return RangeDraft(
      start: AyahIdentifier(surah: start.surah, ayah: start.realAyah),
      end: rangeEnd ?? to ?? RangeDraft.lastAyahOf(start.surah),
      eachAyah: eachAyahRepeat,
      passage: rangeRepeat,
      endless: endless,
      pause: repeatPause,
    );
  }

  @override
  List<Object?> get props => [
    currentAyah,
    isPlaying,
    isPaused,
    isAutoPlaying,
    isLoading,
    isPlayingBasmala,
    error,
    failure,
    requestedAyah,
    failedNext,
    reciter,
    speed,
    rangeStart,
    rangeEnd,
    openStart,
    eachAyahRepeat,
    rangeRepeat,
    infiniteRepeat,
    infiniteTarget,
    repeatPause,
    currentAyahPlayCount,
    currentRangePass,
    playedFromNetwork,
    isWaiting,
    isSlow,
    isRepeatPause,
    pauseCause,
    sleepTimer,
    sleepAt,
  ];

  PlaybackState copyWith({
    AyahIdentifier? currentAyah,
    bool? isPlaying,
    bool? isPaused,
    bool? isAutoPlaying,
    bool? isLoading,
    bool? isPlayingBasmala,
    String? error,
    PlaybackFailure? failure,
    AyahIdentifier? requestedAyah,
    AyahIdentifier? failedNext,
    Reciter? reciter,
    double? speed,
    AyahIdentifier? rangeStart,
    AyahIdentifier? rangeEnd,
    bool? openStart,
    int? eachAyahRepeat,
    int? rangeRepeat,
    bool? infiniteRepeat,
    RepeatTarget? infiniteTarget,
    RepeatPause? repeatPause,
    int? currentAyahPlayCount,
    int? currentRangePass,
    bool? playedFromNetwork,
    bool? isWaiting,
    bool? isSlow,
    bool? isRepeatPause,
    PauseCause? pauseCause,
    SleepTimer? sleepTimer,
    DateTime? sleepAt,
    bool clearCurrentAyah = false,
    bool clearRange = false,
    bool clearRequested = false,
    bool clearError = false,
    bool clearFailedNext = false,
    bool clearPauseCause = false,
    bool clearSleep = false,
  }) => PlaybackState(
    currentAyah: clearCurrentAyah ? null : (currentAyah ?? this.currentAyah),
    isPlaying: isPlaying ?? this.isPlaying,
    isPaused: isPaused ?? this.isPaused,
    isAutoPlaying: isAutoPlaying ?? this.isAutoPlaying,
    isLoading: isLoading ?? this.isLoading,
    isPlayingBasmala: isPlayingBasmala ?? this.isPlayingBasmala,
    error: clearError ? null : (error ?? this.error),
    failure: clearError ? null : (failure ?? this.failure),
    requestedAyah: clearRequested
        ? null
        : (requestedAyah ?? this.requestedAyah),
    failedNext: clearFailedNext ? null : (failedNext ?? this.failedNext),
    reciter: reciter ?? this.reciter,
    speed: speed ?? this.speed,
    rangeStart: clearRange ? null : (rangeStart ?? this.rangeStart),
    rangeEnd: clearRange ? null : (rangeEnd ?? this.rangeEnd),
    openStart: openStart ?? this.openStart,
    eachAyahRepeat: eachAyahRepeat ?? this.eachAyahRepeat,
    rangeRepeat: rangeRepeat ?? this.rangeRepeat,
    infiniteRepeat: infiniteRepeat ?? this.infiniteRepeat,
    infiniteTarget: infiniteTarget ?? this.infiniteTarget,
    repeatPause: repeatPause ?? this.repeatPause,
    currentAyahPlayCount: currentAyahPlayCount ?? this.currentAyahPlayCount,
    currentRangePass: currentRangePass ?? this.currentRangePass,
    playedFromNetwork: playedFromNetwork ?? this.playedFromNetwork,
    isWaiting: isWaiting ?? this.isWaiting,
    isSlow: isSlow ?? this.isSlow,
    isRepeatPause: isRepeatPause ?? this.isRepeatPause,
    pauseCause: clearPauseCause ? null : (pauseCause ?? this.pauseCause),
    sleepTimer: clearSleep ? null : (sleepTimer ?? this.sleepTimer),
    sleepAt: clearSleep ? null : (sleepAt ?? this.sleepAt),
  );
}
