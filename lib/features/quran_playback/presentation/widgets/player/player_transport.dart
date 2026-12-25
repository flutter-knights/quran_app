import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_circle.dart';

class PlayerTransport extends StatelessWidget {
  const PlayerTransport({
    super.key,
    required this.state,
    required this.onStart,
  });

  final PlaybackState state;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 90,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Center(
        child: state.isActive
            ? Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 30,
                children: [
                  SkipButton(state, forward: false),
                  PlayerCircle(state, size: 76),
                  SkipButton(state, forward: true),
                ],
              )
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                ),
                child: AppButton(
                  PendingS.of(context).player_start,
                  key: const ValueKey('player-start'),
                  expand: true,
                  onPressed: onStart,
                ),
              ),
      ),
    ),
  );
}

class SkipButton extends StatelessWidget {
  const SkipButton(this.state, {super.key, required this.forward});

  final PlaybackState state;
  final bool forward;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.read<PlaybackCubit>();
    return forward
        ? AppIconButton(
            AppIcons.next,
            label: s.reader_nextAyah,
            onPressed: state.canSkipNext ? cubit.skipNext : null,
          )
        : AppIconButton(
            AppIcons.prev,
            label: s.reader_previousAyah,
            onPressed: state.canSkipPrevious ? cubit.skipPrevious : null,
          );
  }
}
