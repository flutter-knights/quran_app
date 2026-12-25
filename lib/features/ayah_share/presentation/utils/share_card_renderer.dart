import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:quran_app/config/theme/app_type.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/core/helper%20functions/numeral_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ayah_share/domain/entities/share_card_content.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_canvas.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_layout.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_grid.dart';

typedef ShareImageLoader = Future<ui.Image> Function(String asset);

Future<ui.Image> loadAssetImage(String asset) async {
  final buffer = await ui.ImmutableBuffer.fromAsset(asset);
  final codec = await ui.instantiateImageCodecFromBuffer(buffer);
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

const _unit = shareCardWidth / 350;
const _topPad = 18 * _unit;
const _nameGap = 6 * _unit;
const _footGap = 12 * _unit;
const _bottomPad = 14 * _unit;
const _wordWidth = 66 * _unit;

TextStyle tafsirBodyStyle(String body) =>
    body.length > 600 ? AppType.caption.weight(FontWeight.w400) : AppType.body;

class ShareCardCrops {
  ShareCardCrops({
    required this.ayah,
    required this.layout,
    required this.pieces,
  });

  final AyahIdentifier ayah;
  final ShareCardLayout layout;
  final List<({ShareCardSlice slice, ui.Image image})> pieces;
  var _disposed = false;

  void paint(Canvas canvas, PaperColors colors) {
    for (final (:slice, :image) in pieces) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        slice.dst,
        Paint()
          ..filterQuality = FilterQuality.high
          ..colorFilter = ColorFilter.mode(
            slice.ornament ? colors.accent : colors.ink,
            BlendMode.srcIn,
          ),
      );
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final piece in pieces) {
      piece.image.dispose();
    }
  }
}

Future<ui.Image> _cut(ui.Image source, Rect src) {
  final width = src.width.round();
  final height = src.height.round();
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    source,
    src,
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint(),
  );
  final picture = recorder.endRecording();
  final image = picture.toImage(width, height);
  picture.dispose();
  return image;
}

Future<ui.Image> _keepLine(ui.Image cut, ShareCardSlice slice) async {
  final line = slice.line;
  if (line == null) return cut;
  try {
    final rgba = (await cut.toByteData())!;
    keepLineInk(rgba, cut.width, line: line, top: slice.src.top.round());
    final masked = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba.buffer.asUint8List(),
      cut.width,
      cut.height,
      ui.PixelFormat.rgba8888,
      masked.complete,
    );
    return await masked.future;
  } finally {
    cut.dispose();
  }
}

class ShareCardRenderer {
  ShareCardRenderer({ShareImageLoader loadImage = loadAssetImage})
    : _loadImage = loadImage;

  final ShareImageLoader _loadImage;

  Future<ShareCardCrops> prepare(ShareCardContent content) async {
    final layout = shareCardLayout(
      ayah: content.ayah,
      pageBounds: content.pageBounds,
    );
    final pieces = <({ShareCardSlice slice, ui.Image image})>[];
    try {
      for (final (asset, ornament) in [
        (AssetsDir.mushafPage(content.page), false),
        (AssetsDir.mushafPageAccent(content.page), true),
      ]) {
        final page = await _loadImage(asset);
        try {
          for (final slice in layout.slices) {
            if (slice.ornament != ornament) continue;
            final image = await _keepLine(await _cut(page, slice.src), slice);
            pieces.add((slice: slice, image: image));
          }
        } finally {
          page.dispose();
        }
      }
      return ShareCardCrops(ayah: content.ayah, layout: layout, pieces: pieces);
    } catch (_) {
      for (final piece in pieces) {
        piece.image.dispose();
      }
      rethrow;
    }
  }

  Future<Uint8List> compose(
    ShareCardCrops crops, {
    required PaperColors colors,
    String? tafsir,
  }) async {
    final name = layoutText(
      surahTitle(crops.ayah),
      AppType.heading,
      colors.ink,
      unit: _unit,
    );
    final foot = layoutText(
      PendingS.forLanguage(
        'ar',
      ).reader_ayah('${crops.ayah.ayah}'.toIndicNumerals('ar')),
      AppType.caption.weight(FontWeight.w600),
      colors.note,
      unit: _unit,
    );
    final block = tafsir == null
        ? null
        : TafsirBlock(tafsir, tafsirBodyStyle(tafsir), colors, unit: _unit);
    PictureInfo? word;
    ui.Picture? picture;
    try {
      word = await loadBrandWord(colors.ink);
      const wordHeight = _wordWidth / brandWordAspect;
      final footHeight = math.max(foot.height * _unit, wordHeight);
      final linesTop = _topPad + name.height * _unit + _nameGap;
      final tafsirTop = linesTop + crops.layout.height;
      final footTop = tafsirTop + (block?.height ?? 0) + _footGap;
      final height = footTop + footHeight + _bottomPad;
      final k = math.min(1.0, shareCardMaxHeight / height);

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawPaint(Paint()..color = colors.background)
        ..scale(k);
      paintText(canvas, name, _topPad, _unit);
      canvas
        ..save()
        ..translate(0, linesTop);
      crops.paint(canvas, colors);
      canvas.restore();
      block?.paint(canvas, tafsirTop);
      paintText(
        canvas,
        foot,
        footTop + (footHeight - foot.height * _unit) / 2,
        _unit,
      );
      paintBrandWord(
        canvas,
        word,
        Offset(shareCardMargin, footTop + (footHeight - wordHeight) / 2),
        _wordWidth,
      );
      picture = recorder.endRecording();
      return await pngOf(picture, shareCardWidth * k, height * k);
    } finally {
      name.dispose();
      foot.dispose();
      block?.dispose();
      word?.picture.dispose();
      picture?.dispose();
    }
  }
}
