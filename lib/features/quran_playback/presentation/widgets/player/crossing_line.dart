import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';

class CrossingLine extends StatelessWidget {
  const CrossingLine(this.draft, {super.key, required this.label});

  final RangeDraft draft;
  final String label;

  @override
  Widget build(BuildContext context) {
    final count = draft.ayahCount;
    final firstPart = RangeDraft.countBetween(
      draft.start,
      RangeDraft.lastAyahOf(draft.start.surah),
    );
    return Semantics(
      container: true,
      label: label,
      child: SizedBox(
        height: 34,
        child: CustomPaint(
          size: Size.infinite,
          painter: _CrossingPainter(
            ticks: [
              for (var n = 1; n < count - 1; n += math.max(1, count ~/ 12))
                n / (count - 1),
            ],
            join: firstPart / (count - 1),
            ink: context.furqan.ink,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

class _CrossingPainter extends CustomPainter {
  const _CrossingPainter({
    required this.ticks,
    required this.join,
    required this.ink,
    required this.rtl,
  });

  final List<double> ticks;
  final double join;
  final Color ink;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = ink;
    void tooth(double at, double width, double height) {
      final x = (rtl ? 1 - at : at) * (size.width - width);
      canvas.drawRect(
        Rect.fromLTWH(x, size.height - height, width, height),
        paint,
      );
    }

    canvas.drawRect(Rect.fromLTWH(0, size.height - 9, size.width, 9), paint);
    tooth(0, 4, 26);
    tooth(1, 4, 26);
    tooth(join, 5, 34);
    for (final tick in ticks) {
      tooth(tick, 3, 18);
    }
  }

  @override
  bool shouldRepaint(_CrossingPainter old) =>
      join != old.join || ink != old.ink || rtl != old.rtl;
}
