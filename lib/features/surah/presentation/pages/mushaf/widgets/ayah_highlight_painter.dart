import 'package:flutter/material.dart';

import '../../../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../../../../quran_playback/domain/entities/range_draft.dart';
import '../../../../domain/entities/ayah_bound_entity.dart';

typedef AyahWash = ({
  AyahIdentifier? recited,
  AyahIdentifier? selected,
  RangeDraft? range,
});

class AyahHighlightPainter extends CustomPainter {
  const AyahHighlightPainter({
    required this.ayahs,
    required this.wash,
    required this.previous,
    required this.played,
    required this.selected,
    required this.progress,
  });

  final List<AyahBoundEntity> ayahs;
  final AyahWash wash;
  final AyahWash previous;
  final Color played;
  final Color selected;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    Color? colorOf(AyahWash wash, AyahIdentifier ayah) {
      if (ayah == wash.recited) return played;
      final chosen =
          ayah == wash.selected || (wash.range?.contains(ayah) ?? false);
      return chosen ? selected : null;
    }

    for (final bound in ayahs) {
      final from = colorOf(previous, bound.ayah);
      final to = colorOf(wash, bound.ayah);
      if (from == null && to == null) continue;
      final color = Color.lerp(
        from ?? to!.withValues(alpha: 0),
        to ?? from!.withValues(alpha: 0),
        progress,
      )!;
      for (final line in bound.lines) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              line.x * size.width,
              line.y * size.height,
              line.w * size.width,
              line.h * size.height,
            ),
            const Radius.circular(3),
          ),
          Paint()..color = color,
        );
      }
    }
  }

  @override
  bool shouldRepaint(AyahHighlightPainter old) =>
      old.wash != wash ||
      old.previous != previous ||
      old.progress != progress ||
      old.played != played ||
      old.selected != selected ||
      !identical(old.ayahs, ayahs);
}
