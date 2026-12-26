import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:quran/quran.dart' as quran;

import '../../../../core/constants/assets_dir.dart';
import '../../../../core/di/service_locator.dart';
import '../../../ayah_share/presentation/utils/share_card_renderer.dart'
    show ShareImageLoader, loadAssetImage;
import '../../../quran_playback/domain/entities/ayah_identifier.dart';
import '../../domain/entities/ayah_bound_entity.dart';
import '../../domain/entities/normalized_rect.dart';
import '../../domain/usecases/get_mushaf_page.dart';
import 'mushaf_grid.dart';
import 'reader_rules.dart';

const _rise = 22.0;
const _drop = 12.0;

typedef AyahLineSlice = ({bool ornament, ui.Rect src, ui.Rect dst, int? line});

class AyahLines {
  const AyahLines({
    required this.width,
    required this.count,
    required this.whole,
    required this.slices,
  });

  final double width;
  final int count;
  final bool whole;
  final List<AyahLineSlice> slices;

  double get height => heightOf(count);

  static double heightOf(int lines) => lines * mushafLineHeight + _rise + _drop;
}

AyahLines? ayahLines({
  required AyahIdentifier ayah,
  required List<AyahBoundEntity> bounds,
  required int maxLines,
  bool centered = false,
}) {
  final rects = bounds.where((b) => b.ayah == ayah).firstOrNull?.lines ?? [];
  if (rects.isEmpty) return null;
  final onPage = [for (final b in bounds) ...b.lines];
  final shown = math.min(maxLines, rects.length);
  final cells = [
    for (final rect in rects.take(shown))
      (
        rect: rect,
        edges: rowEdges(rect, onPage),
        src: rowSource(rect, rowEdges(rect, onPage)),
      ),
  ];
  double left(int i) =>
      cells[i].src.left + (cells[i].edges.leftOpen ? mushafOuterPad : 0);
  double right(int i) =>
      cells[i].src.right - (cells[i].edges.rightOpen ? mushafOuterPad : 0);
  final widest = [
    for (var i = 0; i < shown; i++) right(i) - left(i),
  ].reduce(math.max);
  final width = math.max(widest, mushafColumnWidth);
  final slices = <AyahLineSlice>[];
  for (final (i, cell) in cells.indexed) {
    final core = right(i) - left(i);
    final offset = ui.Offset(
      (centered ? (width - core) / 2 : width - core) - left(i),
      _rise + i * mushafLineHeight - cell.src.top,
    );
    final ink = lineInkSource(cell.rect, cell.edges);
    slices.add((
      ornament: false,
      src: ink,
      dst: ink.shift(offset),
      line: gridLineOf(cell.rect),
    ));
    if (i == rects.length - 1) {
      final mark = accentSource(cell.rect, cell.edges);
      slices.add((
        ornament: true,
        src: mark,
        dst: mark.shift(offset),
        line: null,
      ));
    }
  }
  return AyahLines(
    width: width,
    count: shown,
    whole: shown == rects.length,
    slices: slices,
  );
}

AyahLines? runLines({
  required AyahIdentifier ayah,
  required List<AyahBoundEntity> bounds,
  required int maxLines,
}) {
  final first = bounds
      .where((b) => b.ayah == ayah)
      .firstOrNull
      ?.lines
      .firstOrNull;
  if (first == null) return null;
  final start = gridLineOf(first);
  final rows = <({NormalizedRect row, List<NormalizedRect> ends})>[];
  while (rows.length < maxLines) {
    final line = start + rows.length;
    final on = [
      for (final b in bounds)
        if (b.ayah.ayah > 0)
          for (final r in b.lines)
            if (gridLineOf(r) == line) (rect: r, ends: r == b.lines.last),
    ];
    if (on.isEmpty) break;
    double edge(
      double Function(NormalizedRect) of,
      double Function(double, double) pick,
    ) => on.map((r) => of(r.rect)).reduce(pick);
    final left = edge((r) => r.x, math.min);
    final top = edge((r) => r.y, math.min);
    rows.add((
      row: NormalizedRect(
        x: left,
        y: top,
        w: edge((r) => r.x + r.w, math.max) - left,
        h: edge((r) => r.y + r.h, math.max) - top,
      ),
      ends: [
        for (final r in on)
          if (r.ends) r.rect,
      ],
    ));
  }
  final page = mushafPageSize.width;
  final left = rows.map((r) => r.row.x * page).reduce(math.min);
  final right = rows.map((r) => (r.row.x + r.row.w) * page).reduce(math.max);
  final width = math.max(right - left, mushafColumnWidth);
  final onPage = [for (final b in bounds) ...b.lines];
  final slices = <AyahLineSlice>[];
  for (final (i, (:row, :ends)) in rows.indexed) {
    final edges = rowEdges(row, [row]);
    final offset = ui.Offset(
      (width - left - right) / 2,
      _rise + i * mushafLineHeight - rowSource(row, edges).top,
    );
    final ink = lineInkSource(row, edges);
    slices.add((
      ornament: false,
      src: ink,
      dst: ink.shift(offset),
      line: start + i,
    ));
    for (final end in ends) {
      final mark = accentSource(end, rowEdges(end, onPage));
      slices.add((
        ornament: true,
        src: mark,
        dst: mark.shift(offset),
        line: null,
      ));
    }
  }
  return AyahLines(
    width: width,
    count: rows.length,
    whole: rows.length == maxLines,
    slices: slices,
  );
}

class AyahLinesArt {
  const AyahLinesArt({required this.lines, required this.ink, this.ornament});

  final AyahLines lines;
  final ui.Image ink;
  final ui.Image? ornament;

  AyahLinesArt clone() =>
      AyahLinesArt(lines: lines, ink: ink.clone(), ornament: ornament?.clone());

  void dispose() {
    ink.dispose();
    ornament?.dispose();
  }
}

typedef AyahLinesKey = ({
  AyahIdentifier ayah,
  int maxLines,
  int width,
  bool centered,
  bool run,
});

typedef BoundsLoader = Future<List<AyahBoundEntity>> Function(int page);

class AyahLinesStore {
  AyahLinesStore({
    BoundsLoader? loadBounds,
    ShareImageLoader loadImage = loadAssetImage,
    this.capacity = 16,
  }) : _loadBounds = loadBounds ?? _bundled,
       _loadImage = loadImage;

  static final shared = AyahLinesStore();

  final BoundsLoader _loadBounds;
  final ShareImageLoader _loadImage;
  final int capacity;
  final _art = <AyahLinesKey, AyahLinesArt>{};
  final _pending = <AyahLinesKey, Future<bool>>{};
  final _wanted = <AyahLinesKey, List<bool Function()>>{};
  Future<void> _queue = Future.value();

  static Future<List<AyahBoundEntity>> _bundled(int page) async =>
      (await sl<GetMushafPage>()(
        page,
      )).fold((failure) => throw StateError('$failure'), (e) => e.ayahs);

  @visibleForTesting
  int get held => _art.length;

  AyahLinesArt? peek(AyahLinesKey key) {
    final art = _art.remove(key);
    if (art == null) return null;
    _art[key] = art;
    return art.clone();
  }

  Future<AyahLinesArt?> load(
    AyahLinesKey key, {
    bool Function() wanted = _always,
  }) async {
    if (!_art.containsKey(key)) {
      _wanted.putIfAbsent(key, () => []).add(wanted);
      final loaded = await (_pending[key] ??= _enqueue(key).whenComplete(() {
        _pending.remove(key);
        _wanted.remove(key);
      }));
      if (!loaded) return null;
    }
    return peek(key);
  }

  static bool _always() => true;

  Future<bool> _enqueue(AyahLinesKey key) {
    final done = Completer<bool>();
    _queue = _queue.then((_) async {
      if (!_wanted[key]!.any((wanted) => wanted())) {
        return done.complete(false);
      }
      try {
        final art = await _render(key);
        if (art == null) return done.complete(false);
        _art[key] = art;
        while (_art.length > capacity) {
          _art.remove(_art.keys.first)!.dispose();
        }
        done.complete(true);
      } catch (_) {
        done.complete(false);
      }
    });
    return done.future;
  }

  Future<AyahLinesArt?> _render(AyahLinesKey key) async {
    final page = quran.getPageNumber(key.ayah.surah, key.ayah.realAyah);
    final bounds = await _loadBounds(page);
    final lines = key.run
        ? runLines(ayah: key.ayah, bounds: bounds, maxLines: key.maxLines)
        : ayahLines(
            ayah: key.ayah,
            bounds: bounds,
            maxLines: key.maxLines,
            centered: key.centered,
          );
    if (lines == null) return null;
    final ink = await _layer(AssetsDir.mushafPage(page), key.width, lines, [
      for (final s in lines.slices)
        if (!s.ornament) s,
    ]);
    final marks = [
      for (final s in lines.slices)
        if (s.ornament) s,
    ];
    try {
      return AyahLinesArt(
        lines: lines,
        ink: ink,
        ornament: marks.isEmpty
            ? null
            : await _layer(
                AssetsDir.mushafPageAccent(page),
                key.width,
                lines,
                marks,
              ),
      );
    } catch (_) {
      ink.dispose();
      rethrow;
    }
  }

  Future<ui.Image> _layer(
    String asset,
    int width,
    AyahLines lines,
    List<AyahLineSlice> slices,
  ) async {
    final page = await _loadImage(asset);
    final cuts = <ui.Image>[];
    try {
      for (final slice in slices) {
        cuts.add(await _cut(page, slice));
      }
    } catch (_) {
      for (final cut in cuts) {
        cut.dispose();
      }
      rethrow;
    } finally {
      page.dispose();
    }
    final scale = width / lines.width;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(scale);
    for (final (i, slice) in slices.indexed) {
      canvas.drawImageRect(
        cuts[i],
        ui.Offset.zero & slice.src.size,
        slice.dst,
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    }
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(width, (lines.height * scale).ceil());
    } finally {
      picture.dispose();
      for (final cut in cuts) {
        cut.dispose();
      }
    }
  }

  Future<ui.Image> _cut(ui.Image page, AyahLineSlice slice) async {
    final width = slice.src.width.round();
    final height = slice.src.height.round();
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImage(page, -slice.src.topLeft, ui.Paint());
    final picture = recorder.endRecording();
    final cut = await picture.toImage(width, height);
    picture.dispose();
    final line = slice.line;
    if (line == null) return cut;
    try {
      final pixels = (await cut.toByteData())!.buffer.asUint8List();
      final kept = await compute(_keep, (
        pixels: pixels,
        width: width,
        line: line,
        top: slice.src.top.round(),
      ));
      final masked = Completer<ui.Image>();
      ui.decodeImageFromPixels(
        kept,
        width,
        height,
        ui.PixelFormat.rgba8888,
        masked.complete,
      );
      return await masked.future;
    } finally {
      cut.dispose();
    }
  }
}

Uint8List _keep(({Uint8List pixels, int width, int line, int top}) job) {
  keepLineInk(
    ByteData.sublistView(job.pixels),
    job.width,
    line: job.line,
    top: job.top,
  );
  return job.pixels;
}
