import 'dart:ui';

import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/ayah_bound_entity.dart';
import 'package:quran_app/features/surah/presentation/utils/ayah_lines.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';

const playerAyahLines = 2;

double playerAyahHeight(double width) =>
    AyahLines.heightOf(playerAyahLines) * width / mushafColumnWidth;

List<Rect> othersOnAyahLines(
  AyahIdentifier ayah,
  List<AyahBoundEntity> bounds,
) {
  final lines = runLines(ayah: ayah, bounds: bounds, maxLines: playerAyahLines);
  if (lines == null) return const [];
  final onPage = [for (final b in bounds) ...b.lines];
  final own = bounds.firstWhere((b) => b.ayah == ayah).lines;
  final rows = [
    for (final slice in lines.slices)
      if (!slice.ornament) slice,
  ];
  final top = AyahLines.heightOf(0) / 2;
  final veils = <Rect>[];
  for (final (i, row) in rows.indexed) {
    final shift = row.dst.left - row.src.left;
    final from = i == 0 ? 0.0 : top + i * mushafLineHeight;
    final to = i == rows.length - 1
        ? lines.height
        : top + (i + 1) * mushafLineHeight;
    void veil(double left, double right) {
      if (right > left) {
        veils.add(
          Rect.fromLTRB(
            left / lines.width,
            from / lines.height,
            right / lines.width,
            to / lines.height,
          ),
        );
      }
    }

    final mine = own.where((r) => gridLineOf(r) == row.line).firstOrNull;
    if (mine == null) {
      veil(0, lines.width);
      continue;
    }
    final edges = rowEdges(mine, onPage);
    if (!edges.leftOpen) veil(0, edges.left + shift);
    if (!edges.rightOpen) {
      veil(edges.right + shift, lines.width);
    }
  }
  return veils;
}
