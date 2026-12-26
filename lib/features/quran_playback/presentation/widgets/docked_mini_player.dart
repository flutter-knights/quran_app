import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/mini_player.dart';

class DockedMiniPlayer extends StatelessWidget {
  const DockedMiniPlayer({super.key});

  @override
  Widget build(BuildContext context) =>
      context.select((PlaybackCubit c) => c.state.isActive)
      ? ColoredBox(
          color: context.furqan.raised,
          child: const SafeArea(top: false, child: MiniPlayer()),
        )
      : const SizedBox.shrink();
}
