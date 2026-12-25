import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:quran_app/features/quran_playback/domain/entities/pause_cause.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';

typedef FindPauseCause = Future<PauseCause> Function();

Future<PauseCause> _otherSound() async =>
    const PauseCause(PauseReason.otherSound);

class PlaybackAudioFocus {
  PlaybackAudioFocus({
    required Stream<AudioInterruptionEvent> interruptions,
    required Stream<void> becomingNoisy,
    required Stream<void> refusals,
    required PlaybackCubit cubit,
    FindPauseCause interruptionCause = _otherSound,
  }) : _cubit = cubit {
    _subscriptions = [
      interruptions.listen((event) {
        if (event.begin && event.type != AudioInterruptionType.duck) {
          _pause(interruptionCause);
        }
      }),
      becomingNoisy.listen(
        (_) => _pause(() async => const PauseCause(PauseReason.headphones)),
      ),
      refusals.listen((_) => _pause(interruptionCause)),
    ];
  }

  final PlaybackCubit _cubit;
  late final List<StreamSubscription<Object?>> _subscriptions;

  Future<void> _pause(FindPauseCause cause) async {
    final state = _cubit.state;
    if (!state.isPlaying && !state.isLoading) return;
    unawaited(_cubit.pause());
    _cubit.explainPause(await cause());
  }

  Future<void> dispose() async {
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
  }
}

Future<PlaybackAudioFocus?> connectAudioFocus({
  required Future<AudioSession> Function() session,
  required Stream<void> refusals,
  required PlaybackCubit cubit,
  FindPauseCause interruptionCause = _otherSound,
}) async {
  try {
    final s = await session();
    await s.configure(
      const AudioSessionConfiguration.speech().copyWith(
        androidWillPauseWhenDucked: false,
      ),
    );
    return PlaybackAudioFocus(
      interruptions: s.interruptionEventStream,
      becomingNoisy: s.becomingNoisyEventStream,
      refusals: refusals,
      cubit: cubit,
      interruptionCause: interruptionCause,
    );
  } catch (e) {
    debugPrint('audio focus unavailable: $e');
    return null;
  }
}
