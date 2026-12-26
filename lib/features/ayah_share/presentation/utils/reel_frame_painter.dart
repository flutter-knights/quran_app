import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:quran_app/config/theme/app_type.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/features/ayah_share/domain/entities/reel_segment.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_canvas.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_layout.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_renderer.dart';

const reelUnit = reelWidth / 360;

const _topPad = 64 * reelUnit;
const _bottomPad = 40 * reelUnit;
const _wordWidth = 110 * reelUnit;
const _wordHeight = _wordWidth / brandWordAspect;
const _wordTop = reelHeight - _bottomPad - _wordHeight;
const _wordGap = 18 * reelUnit;
const _breath = 8 * reelUnit;

final reelTafsirStyle = AppType.caption.weight(FontWeight.w400);

String? fitReelTafsir(String body, {required double maxHeight}) {
  final painter = TextPainter(
    textAlign: TextAlign.right,
    textDirection: TextDirection.rtl,
  );
  double heightOf(String text) {
    painter
      ..text = TextSpan(text: text, style: reelTafsirStyle)
      ..layout(maxWidth: (shareCardWidth - 2 * shareCardMargin) / reelUnit);
    return painter.height;
  }

  try {
    if (maxHeight < 3 * heightOf('ا')) return null;
    if (heightOf(body) <= maxHeight) return body;
    final whitespace = RegExp(r'\s');
    final ends = [
      for (var i = 0; i < body.length - 1; i++)
        if (body[i] == '.' && whitespace.hasMatch(body[i + 1])) i + 1,
    ];
    var low = 0;
    var high = ends.length - 1;
    String? best;
    while (low <= high) {
      final mid = (low + high) ~/ 2;
      final candidate = '${body.substring(0, ends[mid])} …';
      if (heightOf(candidate) <= maxHeight) {
        best = candidate;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return best;
  } finally {
    painter.dispose();
  }
}

class _Page {
  _Page(this.crops, this.colors, String footer, String? tafsir)
    : name = layoutText(
        surahTitle(crops.ayah),
        AppType.title.scaled(1.5),
        colors.ink,
        unit: reelUnit,
        align: TextAlign.center,
      ),
      credits = layoutText(
        footer,
        AppType.caption.scaled(1.5).weight(FontWeight.w600),
        colors.note,
        unit: reelUnit,
        align: TextAlign.center,
      ) {
    final fitted = tafsir == null ? null : _fit(tafsir);
    if (fitted != null) {
      block = TafsirBlock(fitted, reelTafsirStyle, colors, unit: reelUnit);
    }
  }

  final ShareCardCrops crops;
  final PaperColors colors;
  final TextPainter name;
  final TextPainter credits;
  TafsirBlock? block;

  double get top => _topPad + name.height * reelUnit + _breath;
  double get creditsTop => _wordTop - _wordGap - credits.height * reelUnit;
  double get room => creditsTop - _breath - top;
  double get scale => math.min(1, room / math.max(1, crops.layout.height));

  String? _fit(String tafsir) {
    final heading = TafsirBlock.heading(colors, reelUnit);
    final maxHeight =
        (room - crops.layout.height) / reelUnit -
        tafsirRuleGap -
        tafsirHeadingGap -
        heading.height;
    heading.dispose();
    return fitReelTafsir(tafsir, maxHeight: maxHeight);
  }

  void dispose() {
    name.dispose();
    credits.dispose();
    block?.dispose();
  }
}

class ReelFramePainter {
  bool tafsirFits(
    ShareCardCrops crops, {
    required String footer,
    required String tafsir,
  }) {
    final page = _Page(crops, PaperColors.cream, footer, tafsir);
    final fits = page.block != null;
    page.dispose();
    return fits;
  }

  Future<Uint8List> paint(
    ShareCardCrops crops, {
    required PaperColors colors,
    required String footer,
    String? tafsir,
  }) async {
    final page = _Page(crops, colors, footer, tafsir);
    PictureInfo? word;
    ui.Picture? picture;
    try {
      word = await loadBrandWord(colors.ink);
      final scale = page.scale;
      final lines = crops.layout.height * scale;
      final used = lines + (page.block?.height ?? 0);
      final linesTop = page.top + (page.room - used) / 2;

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)
        ..drawPaint(Paint()..color = colors.background);
      paintText(canvas, page.name, _topPad, reelUnit);
      canvas
        ..save()
        ..translate(
          (reelWidth - reelWidth * scale) / 2 + crops.layout.toCentre * scale,
          linesTop,
        )
        ..scale(scale);
      crops.paint(canvas, colors);
      canvas.restore();
      page.block?.paint(canvas, linesTop + lines);
      paintText(canvas, page.credits, page.creditsTop, reelUnit);
      paintBrandWord(
        canvas,
        word,
        const Offset((reelWidth - _wordWidth) / 2, _wordTop),
        _wordWidth,
      );
      picture = recorder.endRecording();
      return await pngOf(picture, reelWidth, reelHeight);
    } finally {
      page.dispose();
      word?.picture.dispose();
      picture?.dispose();
    }
  }
}
