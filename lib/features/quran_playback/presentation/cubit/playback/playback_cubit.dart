import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/errors/failure.dart';
import '../../../../../core/helper functions/basmala_helpers.dart';
import '../../../../settings/presentation/cubit/settings_cubit.dart';
import '../../../domain/entities/ayah_identifier.dart';
import '../../../domain/entities/pause_cause.dart';
import '../../../domain/entities/playback_failure.dart';
import '../../../domain/entities/range_draft.dart';
import '../../../domain/entities/reciter.dart';
import '../../../domain/entities/repeat_pause.dart';
import '../../../domain/entities/sleep_timer.dart';
import '../../../domain/repositories/quran_playback_repo.dart';
import '../../../domain/services/aya_sequence_service.dart';
import 'playback_state.dart';
import 'playback_step.dart';

export 'playback_step.dart';

class PlaybackCubit extends Cubit<PlaybackState> {
  PlaybackCubit({
    required this.ayahSequenceService,
    required this.repository,
    required this.settingsCubit,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(
         PlaybackState(
           speed: settingsCubit.state.settingsModel.playbackSpeed,
           reciter: settingsCubit.state.settingsModel.defaultReciter,
         ),
       ) {
    _ayahSub = repository.currentAyahStream.listen((ayah) {
      if (isClosed) return;
      emit(
        state.copyWith(
          currentAyah: ayah,
          isPlaying: true,
          isPaused: false,
          isLoading: false,
          clearError: true,
          clearPauseCause: true,
        ),
      );
      _preloadNextAyahs(ayah);
    });
    _completeSub = repository.onAudioCompleted.listen((_) {
      if (!isClosed) _onCompleted();
    });
  }

  static const slowAfter = Duration(seconds: 10);
  static const _basmala = AyahIdentifier(surah: 1, ayah: 1);

  final AyahSequenceService ayahSequenceService;
  final QuranPlaybackRepo repository;
  final SettingsCubit settingsCubit;
  final DateTime Function() _now;

  late final StreamSubscription<AyahIdentifier> _ayahSub;
  late final StreamSubscription<void> _completeSub;

  var _playGeneration = 0;
  var _readyGeneration = 0;
  var _held = false;
  AyahIdentifier? _heldAyah;
  PlaybackStep? _pending;
  Timer? _slowTimer;

  Future<void> playSelected(AyahIdentifier ayah) =>
      _start(ayah, RangeDraft.lastAyahOf(ayah.surah), openStart: true);

  Future<void> playRange({
    required AyahIdentifier start,
    required AyahIdentifier end,
  }) => _start(start, end);

  Future<void> _start(
    AyahIdentifier start,
    AyahIdentifier end, {
    bool openStart = false,
    bool held = false,
  }) async {
    final first = AyahIdentifier(surah: start.surah, ayah: start.realAyah);
    _release();
    if (held) _hold();
    emit(
      state
          .copyWith(clearRange: true)
          .copyWith(
            rangeStart: openStart ? null : first,
            rangeEnd: end,
            isAutoPlaying: true,
            isLoading: true,
            isPaused: held,
            currentAyahPlayCount: 1,
            currentRangePass: 1,
            requestedAyah: first,
            clearError: true,
            clearPauseCause: true,
            playedFromNetwork: false,
            sleepAt: state.sleepAt ?? _sleepTime(state.sleepTimer),
          ),
    );
    await _playAyah(first);
  }

  bool applyRange(RangeDraft draft) {
    final previous = state;
    final next = previous.copyWith(
      eachAyahRepeat: draft.eachAyah,
      rangeRepeat: draft.passage,
      infiniteRepeat: draft.endless != null,
      infiniteTarget: draft.endless,
      repeatPause: draft.pause,
    );
    final at = previous.skipOrigin;
    if (at == null) {
      emit(next);
      return false;
    }
    final inside =
        at.compareTo(draft.start) >= 0 && at.compareTo(draft.end) <= 0;
    final sameStart = draft.start == (previous.rangeStart ?? draft.start);
    if (inside && sameStart) {
      emit(
        next.copyWith(
          rangeStart: draft.start,
          rangeEnd: draft.end,
          currentAyahPlayCount: 1,
          currentRangePass: 1,
        ),
      );
      if (_pending != null) {
        _pending = nextPlaybackStep(state, ayahSequenceService);
      }
      return false;
    }
    emit(next);
    unawaited(
      _start(
        draft.start,
        draft.end,
        held: previous.isPaused && previous.error == null,
      ),
    );
    return true;
  }

  Future<void> _playAyah(AyahIdentifier ayah) async {
    if (isClosed) return;
    final generation = ++_playGeneration;
    bool stale() => isClosed || generation != _playGeneration;

    final reciter = state.reciter;
    final withBasmala = ayah.ayah == 1 && surahHasBasmala(ayah.surah);
    final cached = repository.isAyahCached(ayah: ayah, reciter: reciter);
    final waits =
        !cached ||
        (withBasmala &&
            !repository.isAyahCached(ayah: _basmala, reciter: reciter));
    emit(
      state.copyWith(
        requestedAyah: ayah,
        isWaiting: waits,
        isSlow: false,
        isRepeatPause: false,
        clearFailedNext: true,
      ),
    );
    _slowTimer?.cancel();
    if (waits) {
      _slowTimer = Timer(slowAfter, () {
        if (!stale()) emit(state.copyWith(isSlow: true));
      });
    }

    String? basmalaPath;
    if (withBasmala) {
      final prepared = await repository.prepareAyahAudio(
        ayah: _basmala,
        reciter: reciter,
      );
      if (stale()) return;
      basmalaPath = prepared.fold((_) => null, (path) => path);
    }

    final result = await repository.prepareAyahAudio(
      ayah: ayah,
      reciter: reciter,
    );
    if (stale()) return;

    Future<void> fail(Failure failure) async {
      if (stale()) return;
      _readyGeneration = generation;
      _slowTimer?.cancel();
      if (state.currentAyah != null) {
        await repository.stop();
        if (stale()) return;
      }
      emit(
        state.copyWith(
          isPlaying: false,
          isLoading: false,
          isPlayingBasmala: false,
          isWaiting: false,
          isSlow: false,
          error: failure.message,
          failure: PlaybackFailure.of(failure),
        ),
      );
    }

    await result.fold(fail, (path) async {
      try {
        await repository.setSpeed(state.speed);
      } finally {
        if (!stale()) _readyGeneration = generation;
      }
      if (stale()) return;
      _slowTimer?.cancel();
      final ready = state.copyWith(
        playedFromNetwork: !cached,
        isPlayingBasmala: false,
        isWaiting: false,
        isSlow: false,
      );
      if (_held) {
        _heldAyah = ayah;
        emit(
          ready.copyWith(
            currentAyah: ayah,
            isPlaying: false,
            isPaused: true,
            isLoading: false,
          ),
        );
        return;
      }
      if (basmalaPath == null) {
        emit(ready);
        repository.notifyAyahChanged(ayah);
        final played = await repository.playPreparedAudio(path);
        return played.fold(fail, (_) async {});
      }
      emit(
        ready.copyWith(
          currentAyah: ayah,
          isPlaying: true,
          isPaused: false,
          isLoading: false,
          isPlayingBasmala: true,
        ),
      );
      final played = await repository.playPreparedAudioSequence(
        [basmalaPath, path],
        onAdvanceToFinalTrack: () {
          if (stale()) return;
          emit(state.copyWith(isPlayingBasmala: false));
          repository.notifyAyahChanged(ayah);
        },
      );
      return played.fold(fail, (_) async {});
    });
  }

  void _onCompleted() {
    if (_readyGeneration != _playGeneration) return;
    if (!state.isAutoPlaying || state.currentAyah == null) return;
    final pending = _pending;
    if (pending != null) {
      if (state.isRepeatPause && !_held) _apply(pending);
      return;
    }
    final step = nextPlaybackStep(state, ayahSequenceService);
    if (step.kind != PlaybackStepKind.stop) {
      if (_sleepIsDue(step)) return _sleep(step);
      if (state.repeatPause != RepeatPause.none) {
        unawaited(_waitForRepeat(step));
        return;
      }
    }
    _apply(step);
  }

  void _apply(PlaybackStep step) {
    _pending = null;
    if (step.kind == PlaybackStepKind.stop) {
      unawaited(stop());
      return;
    }
    emit(
      state.copyWith(
        currentAyahPlayCount: step.nextPlayCount,
        currentRangePass: step.nextPass,
      ),
    );
    unawaited(_playAyah(step.ayah!));
  }

  Future<void> _waitForRepeat(PlaybackStep step) async {
    final generation = ++_playGeneration;
    _readyGeneration = generation;
    _pending = step;
    final length = state.repeatPause.lengthFor(
      ayah: repository.trackDuration,
      speed: state.speed,
    );
    if (length == Duration.zero) return _apply(step);
    emit(state.copyWith(isRepeatPause: true));
    final played = await repository.playSilence(length);
    if (isClosed || generation != _playGeneration) return;
    if (played.isLeft()) _apply(step);
  }

  bool _sleepIsDue(PlaybackStep step) {
    final at = state.sleepAt;
    if (at != null) return !_now().isBefore(at);
    final current = state.currentAyah!;
    return state.sleepTimer == SleepTimer.endOfSurah &&
        step.kind != PlaybackStepKind.repeatAyah &&
        current == RangeDraft.lastAyahOf(current.surah);
  }

  void _sleep(PlaybackStep step) {
    _pending = step;
    _hold();
    emit(
      state.copyWith(
        isPlaying: false,
        isPaused: true,
        clearSleep: true,
        pauseCause: const PauseCause(PauseReason.timer),
      ),
    );
    unawaited(repository.pause());
  }

  void setSleepTimer(SleepTimer? timer) => emit(
    state
        .copyWith(clearSleep: true)
        .copyWith(
          sleepTimer: timer,
          sleepAt: state.isActive ? _sleepTime(timer) : null,
        ),
  );

  DateTime? _sleepTime(SleepTimer? timer) {
    final length = timer?.length;
    return length == null ? null : _now().add(length);
  }

  Future<void> _preloadNextAyahs(AyahIdentifier current) async {
    final generation = _playGeneration;
    final reciter = state.reciter;
    final nextAyahs = ayahSequenceService.getNextAyahs(
      current: current,
      count: 5,
      endSurah: state.rangeEnd?.surah,
      endAyah: state.rangeEnd?.ayah,
    );
    await repository.preloadAyahs(ayahs: nextAyahs, reciter: reciter);
    if (nextAyahs.isEmpty) return;
    final next = nextAyahs.first;
    final prepared = await repository.prepareAyahAudio(
      ayah: next,
      reciter: reciter,
    );
    if (isClosed || generation != _playGeneration || state.error != null) {
      return;
    }
    prepared.fold((_) => emit(state.copyWith(failedNext: next)), (_) {});
  }

  Future<void> retry() async {
    final ayah = state.requestedAyah;
    if (ayah == null) return;
    _release();
    emit(
      state.copyWith(
        clearError: true,
        clearPauseCause: true,
        isLoading: true,
        isPaused: false,
      ),
    );
    await _playAyah(ayah);
  }

  Future<void> skipNext() async {
    final current = state.skipOrigin;
    if (current == null || !state.canSkipNext) return;
    final next = ayahSequenceService.getNextAyah(
      current: current,
      endSurah: state.rangeEnd?.surah,
      endAyah: state.rangeEnd?.ayah,
    );
    if (next != null) await _skipTo(next);
  }

  Future<void> skipPrevious() async {
    final current = state.skipOrigin;
    if (current == null || !state.canSkipPrevious) return;
    final prev = ayahSequenceService.getPreviousAyah(current: current);
    if (prev != null) await _skipTo(prev);
  }

  Future<void> _skipTo(AyahIdentifier ayah) async {
    _release();
    emit(
      state.copyWith(
        clearError: true,
        clearPauseCause: true,
        isLoading: true,
        isPaused: false,
        currentAyahPlayCount: 1,
      ),
    );
    await _playAyah(ayah);
  }

  Future<void> restartCurrent() async {
    final current = state.currentAyah;
    if (current == null) return;
    if (state.error != null) return retry();
    final silent = state.isRepeatPause;
    _release();
    if (silent) return _playAyah(current);
    await repository.seek(Duration.zero);
    await repository.resume();
    emit(
      state.copyWith(isPlaying: true, isPaused: false, clearPauseCause: true),
    );
  }

  Future<void> seek(Duration position) => repository.seek(position);

  Future<void> setSpeed(double speed) async {
    emit(state.copyWith(speed: speed));
    await repository.setSpeed(speed);
    settingsCubit.updatePlaybackSpeed(speed);
  }

  Future<void> setReciter(Reciter reciter) async {
    if (reciter == state.reciter) return;
    final ayah = state.skipOrigin;
    if (ayah == null) {
      emit(state.copyWith(reciter: reciter));
      settingsCubit.updateDefaultReciter(reciter);
      return;
    }
    final paused = state.isPaused;
    _release();
    if (paused) _hold();
    emit(
      state.copyWith(reciter: reciter, clearError: true, isLoading: !paused),
    );
    settingsCubit.updateDefaultReciter(reciter);
    await repository.stop();
    await _playAyah(ayah);
  }

  Future<void> stop() async {
    final generation = ++_playGeneration;
    _release();
    _slowTimer?.cancel();
    await repository.stop();
    if (isClosed || generation != _playGeneration) return;
    emit(PlaybackState(reciter: state.reciter, speed: state.speed));
  }

  Future<void> pause() async {
    _hold();
    emit(
      state.copyWith(isPlaying: false, isPaused: true, clearPauseCause: true),
    );
    await repository.pause();
  }

  void explainPause(PauseCause cause) {
    if (state.isPaused) emit(state.copyWith(pauseCause: cause));
  }

  Future<void> resume() async {
    if (state.error != null) return retry();
    final heldAyah = _heldAyah;
    final pending = _pending;
    final sleepAt = state.sleepAt;
    _release();
    emit(
      state.copyWith(
        isPlaying: true,
        isPaused: false,
        clearPauseCause: true,
        clearSleep: sleepAt != null && !_now().isBefore(sleepAt),
      ),
    );
    if (pending != null) return _apply(pending);
    if (heldAyah != null) return _playAyah(heldAyah);
    await repository.resume();
  }

  void _hold() {
    _held = true;
    repository.holdPlayback(true);
  }

  void _release() {
    _held = false;
    _heldAyah = null;
    _pending = null;
    repository.holdPlayback(false);
  }

  @override
  Future<void> close() async {
    _slowTimer?.cancel();
    await _ayahSub.cancel();
    await _completeSub.cancel();
    return super.close();
  }
}
