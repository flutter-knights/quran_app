import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/docked_mini_player.dart';

class WithMiniPlayer extends StatelessWidget {
  const WithMiniPlayer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final docked =
        context.select((PlaybackCubit c) => c.state.isActive) &&
        MediaQuery.viewInsetsOf(context).bottom == 0;
    return Column(
      children: [
        Expanded(
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: docked,
            child: child,
          ),
        ),
        if (docked) const DockedMiniPlayer(),
      ],
    );
  }
}
