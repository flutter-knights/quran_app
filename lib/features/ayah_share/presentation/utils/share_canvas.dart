import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/app_type.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/line/brand_mark.dart';
import 'package:quran_app/features/ayah_share/presentation/utils/share_card_layout.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';

const brandWordAspect = 502 / 186;
const tafsirRuleGap = 14.0;
const tafsirHeadingGap = 10.0;

const _ruleAlpha = .35;

String surahTitle(AyahIdentifier ayah) => PendingS.forLanguage(
  'ar',
).mushaf_surahTitle(quran.getSurahNameArabic(ayah.surah));

TextPainter layoutText(
  String text,
  TextStyle style,
  Color color, {
  required double unit,
  TextAlign align = TextAlign.right,
}) {
  final width = (shareCardWidth - 2 * shareCardMargin) / unit;
  return TextPainter(
    text: TextSpan(
      text: text,
      style: style.copyWith(color: color),
    ),
    textAlign: align,
    textDirection: TextDirection.rtl,
  )..layout(minWidth: width, maxWidth: width);
}

void paintText(Canvas canvas, TextPainter text, double top, double unit) {
  canvas
    ..save()
    ..translate(shareCardMargin, top)
    ..scale(unit);
  text.paint(canvas, Offset.zero);
  canvas.restore();
}

Future<PictureInfo> loadBrandWord(Color ink) =>
    vg.loadPicture(SvgStringLoader(BrandMark.wordSvg(ink, ink)), null);

void paintBrandWord(
  Canvas canvas,
  PictureInfo word,
  Offset topLeft,
  double width,
) => canvas
  ..save()
  ..translate(topLeft.dx, topLeft.dy)
  ..scale(width / word.size.width)
  ..drawPicture(word.picture)
  ..restore();

class TafsirBlock {
  TafsirBlock(
    String body,
    TextStyle style,
    PaperColors colors, {
    required this.unit,
  }) : _colors = colors,
       _heading = heading(colors, unit),
       _body = layoutText(body, style, colors.note, unit: unit);

  final double unit;
  final PaperColors _colors;
  final TextPainter _heading;
  final TextPainter _body;

  static TextPainter heading(PaperColors colors, double unit) => layoutText(
    PendingS.forLanguage('ar').tafsir_muyassar,
    AppType.caption.weight(FontWeight.w700),
    colors.accent,
    unit: unit,
  );

  double get height =>
      (tafsirRuleGap + tafsirHeadingGap + _heading.height + _body.height) *
      unit;

  void paint(Canvas canvas, double top) {
    final rule = top + tafsirRuleGap * unit;
    final headingTop = rule + tafsirHeadingGap * unit;
    canvas.drawRect(
      Rect.fromLTWH(
        shareCardMargin,
        rule,
        shareCardWidth - 2 * shareCardMargin,
        unit,
      ),
      Paint()..color = _colors.note.withValues(alpha: _ruleAlpha),
    );
    paintText(canvas, _heading, headingTop, unit);
    paintText(canvas, _body, headingTop + _heading.height * unit, unit);
  }

  void dispose() {
    _heading.dispose();
    _body.dispose();
  }
}

Future<Uint8List> pngOf(ui.Picture picture, double width, double height) async {
  final image = await picture.toImage(width.round(), height.round());
  try {
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    return png.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
