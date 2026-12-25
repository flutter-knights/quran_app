import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';

const _mostDots = 5;

class PlayerStatus extends StatelessWidget {
  const PlayerStatus(this.state, {super.key});

  final PlaybackState state;

  bool get _counts =>
      state.isActive &&
      state.eachAyahRepeat > 1 &&
      state.eachAyahRepeat <= _mostDots &&
      state.endless != RepeatTarget.eachAyah &&
      state.error == null &&
      !state.isWaiting &&
      !state.isPaused &&
      !state.isRepeatPause &&
      !state.isPlayingBasmala &&
      state.failedNext == null &&
      state.sleepTimer == null;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final (:text, :strong) = playbackStatus(context, state);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 28),
      child: Center(
        heightFactor: 1,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Flexible(
              child: Semantics(
                liveRegion: true,
                child: AppText(
                  text,
                  role: TextRole.caption,
                  weight: FontWeight.w600,
                  color: strong ? c.ink : c.ink2,
                  align: TextAlign.center,
                ),
              ),
            ),
            if (_counts)
              _Dots(
                count: state.eachAyahRepeat,
                current: state.currentAyahPlayCount,
                sounding: state.isSounding,
              ),
          ],
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({
    required this.count,
    required this.current,
    required this.sounding,
  });

  final int count;
  final int current;
  final bool sounding;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        for (var i = 1; i <= count; i++)
          SizedBox.square(
            dimension: i == current ? 16 : 13,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i > current
                    ? null
                    : i == current && sounding
                    ? c.now
                    : c.ink,
                border: i > current
                    ? Border.all(color: c.ink3, width: 2)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}
