import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';

class PlayerCircle extends StatelessWidget {
  const PlayerCircle(this.state, {super.key, this.size = 52});

  final PlaybackState state;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    final cubit = context.read<PlaybackCubit>();
    final (icon, label, action) = state.error != null
        ? (AppIcons.refresh, s.common_retry, cubit.retry)
        : state.canPause
        ? (AppIcons.pause, s.reader_pause, cubit.pause)
        : (AppIcons.play, s.player_continue, cubit.resume);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (state.isWaiting)
          const Positioned(
            left: -7,
            right: -7,
            top: -7,
            bottom: -7,
            child: _WaitingRing(),
          ),
        Tooltip(
          message: label,
          excludeFromSemantics: true,
          child: Semantics(
            button: true,
            label: label,
            child: Material(
              color: c.solid,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: action,
                child: SizedBox.square(
                  dimension: size,
                  child: Center(
                    child: AppIcon(
                      icon,
                      size: size > 60 ? 32 : 24,
                      color: c.onSolid,
                      filled: state.error == null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WaitingRing extends StatefulWidget {
  const _WaitingRing();

  @override
  State<_WaitingRing> createState() => _WaitingRingState();
}

class _WaitingRingState extends State<_WaitingRing>
    with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(
    vsync: this,
    duration: AppMotion.settle * 2,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.motion.reduced ? _turn.stop() : _turn.repeat();
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _turn,
    child: CustomPaint(
      painter: _RingPainter(context.furqan.ink, context.furqan.line),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.ink, this.line);

  final Color ink;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = line;
    canvas
      ..drawOval(rect, paint)
      ..drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * .27,
        false,
        paint..color = ink,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) => ink != old.ink || line != old.line;
}
