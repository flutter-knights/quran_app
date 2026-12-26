import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/sleep_timer.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_panel.dart';

class PlayerSpeed extends StatelessWidget {
  const PlayerSpeed({super.key, required this.state, required this.onBack});

  final PlaybackState state;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayerPanelHead(s.player_speed, onBack: onBack),
        _ChoiceGrid(
          label: s.player_speed,
          columns: context.largeText ? 2 : 3,
          height: 72,
          children: [
            for (final speed in playbackSpeeds)
              _Choice(
                speedLabel(context, speed),
                semanticsLabel: s.player_speedValue(
                  speedNumber(context, speed),
                ),
                selected: state.speed == speed,
                onTap: () => context.read<PlaybackCubit>().setSpeed(speed),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            12,
            AppSpace.gutter,
            16,
          ),
          child: AppText(
            s.player_speedNote,
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
        ),
      ],
    );
  }
}

class PlayerTimer extends StatelessWidget {
  const PlayerTimer({super.key, required this.state, required this.onBack});

  final PlaybackState state;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayerPanelHead(s.player_sleepTimer, onBack: onBack),
        _ChoiceGrid(
          label: s.player_sleepTimer,
          columns: context.largeText ? 1 : 2,
          height: 54,
          children: [
            for (final timer in [null, ...SleepTimer.values])
              _Choice(
                sleepTimerLabel(context, timer),
                selected: state.sleepTimer == timer,
                onTap: timer == SleepTimer.endOfSurah && !state.reachesSurahEnd
                    ? null
                    : () => context.read<PlaybackCubit>().setSleepTimer(timer),
              ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _ChoiceGrid extends StatelessWidget {
  const _ChoiceGrid({
    required this.label,
    required this.columns,
    required this.height,
    required this.children,
  });

  final String label;
  final int columns;
  final double height;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: label,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        6,
        AppSpace.gutter,
        0,
      ),
      child: Column(
        spacing: 8,
        children: [
          for (var i = 0; i < children.length; i += columns)
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: height),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    for (final child in children.skip(i).take(columns))
                      Expanded(child: child),
                  ],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice(
    this.label, {
    required this.selected,
    required this.onTap,
    this.semanticsLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final radius = BorderRadius.circular(AppRadius.r3);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: onTap != null,
      label: semanticsLabel ?? label,
      excludeSemantics: true,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? .45 : 1,
        child: AppTap(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: context.motion.change,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? c.ink : c.lineStrong,
                width: selected ? 2 : 1.5,
              ),
            ),
            child: Row(
              spacing: 8,
              children: [
                RadioMark(selected: selected),
                Expanded(
                  child: AppText(
                    label,
                    role: TextRole.label,
                    weight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
