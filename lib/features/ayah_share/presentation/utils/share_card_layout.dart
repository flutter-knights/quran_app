import 'dart:math' as math;
import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/domain/entities/ayah_bound_entity.dart';
import 'package:quran_app/features/surah/domain/entities/normalized_rect.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';

const shareCardWidth = 1080.0;
const shareCardMargin = 54.0;
const shareCardMaxHeight = 4096.0;

const _tailMax = 100.0;
const _refit = 1.02;

class ShareCardSlice extends Equatable {
  const ShareCardSlice({required this.src, required this.dst, this.line});

  final Rect src;
  final Rect dst;
  final int? line;

  bool get ornament => line == null;

  @override
  List<Object?> get props => [src, dst, line];
}

typedef ShareCardRow = ({double coreLeft, double coreRight, double top});

class ShareCardLayout {
  const ShareCardLayout({
    required this.slices,
    required this.rows,
    required this.scale,
    required this.mergedTail,
  });

  final List<ShareCardSlice> slices;
  final List<ShareCardRow> rows;
  final double scale;
  final bool mergedTail;

  double get pitch => mushafLineHeight * scale;
  double get height => rows.length * pitch;

  double get toCentre => rows.isEmpty
      ? 0
      : (shareCardMargin - rows.map((row) => row.coreLeft).reduce(math.min)) /
            2;
}

typedef _Piece = ({
  NormalizedRect rect,
  RowEdges edges,
  Rect src,
  Rect ink,
  double core,
});

_Piece _piece(NormalizedRect rect, List<NormalizedRect> pageRects) {
  final edges = rowEdges(rect, pageRects);
  final src = rowSource(rect, edges);
  final pad =
      (edges.leftOpen ? mushafOuterPad : 0) +
      (edges.rightOpen ? mushafOuterPad : 0);
  return (
    rect: rect,
    edges: edges,
    src: src,
    ink: lineInkSource(rect, edges),
    core: src.width - pad,
  );
}

ShareCardSlice _slice(
  _Piece piece,
  Rect src,
  double left,
  double top,
  double scale, {
  int? line,
}) {
  final origin = piece.src.left + (piece.edges.leftOpen ? mushafOuterPad : 0);
  return ShareCardSlice(
    src: src,
    dst: Rect.fromLTRB(
      left + (src.left - origin) * scale,
      top + (src.top - piece.src.top) * scale,
      left + (src.right - origin) * scale,
      top + (src.bottom - piece.src.top) * scale,
    ),
    line: line,
  );
}

ShareCardLayout shareCardLayout({
  required AyahIdentifier ayah,
  required List<AyahBoundEntity> pageBounds,
}) {
  final pageRects = [for (final b in pageBounds) ...b.lines];
  final pieces = [
    for (final rect in pageBounds.firstWhere((b) => b.ayah == ayah).lines)
      _piece(rect, pageRects),
  ];
  final tail =
      pieces.length > 1 &&
          pieces.last.core < _tailMax &&
          pieces.last.edges.rightOpen
      ? pieces.removeLast()
      : null;
  final widths = [
    for (final (i, p) in pieces.indexed)
      p.core + (i == pieces.length - 1 ? tail?.core ?? 0 : 0),
  ];
  final widest = widths.reduce(math.max);
  final scale =
      (shareCardWidth - 2 * shareCardMargin) /
      (widest > mushafColumnWidth * _refit ? widest : mushafColumnWidth);
  final pitch = mushafLineHeight * scale;

  const right = shareCardWidth - shareCardMargin;
  final slices = <ShareCardSlice>[];
  final rows = <ShareCardRow>[];
  for (final (i, piece) in pieces.indexed) {
    final top = i * pitch;
    final last = i == pieces.length - 1;
    var left = right - piece.core * scale;
    var end = piece;
    rows.add((coreLeft: right - widths[i] * scale, coreRight: right, top: top));
    slices.add(
      _slice(piece, piece.ink, left, top, scale, line: gridLineOf(piece.rect)),
    );
    if (last && tail != null) {
      left -= tail.core * scale;
      end = tail;
      slices.add(
        _slice(tail, tail.ink, left, top, scale, line: gridLineOf(tail.rect)),
      );
    }
    if (last) {
      slices.add(
        _slice(end, accentSource(end.rect, end.edges), left, top, scale),
      );
    }
  }

  return ShareCardLayout(
    slices: slices,
    rows: rows,
    scale: scale,
    mergedTail: tail != null,
  );
}
