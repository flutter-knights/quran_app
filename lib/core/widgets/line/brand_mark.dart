import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48, this.inkDot = false})
    : _word = false;

  const BrandMark.word({super.key, double width = 180, this.inkDot = false})
    : size = width,
      _word = true;

  final double size;
  final bool inkDot;
  final bool _word;

  static const label = 'الفرقان';

  static String _hex(Color color) =>
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';

  static String markSvg(Color ink, Color dot) =>
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 200 200"><path fill="${_hex(ink)}" fill-rule="evenodd" d="M0 126H64V100C64 78 78 66 100 66S136 78 136 100V126H200V152H0ZM100 88C92 88 88 92 88 99S92 110 100 110 112 106 112 99 108 88 100 88Z"/><circle fill="${_hex(dot)}" cx="100" cy="38" r="15"/></svg>';

  static String wordSvg(Color ink, Color dot) =>
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="70 0 502 186"><g fill="${_hex(ink)}" fill-rule="evenodd"><path d="M536 12L562 6V136H536Z"/><path d="M488 12L514 6V136H376V112H380V90C380 68 392 56 412 56S444 68 444 90V112H488ZM412 78C405 78 401 82 401 88S405 98 412 98 423 94 423 88 419 78 412 78Z"/><path d="M382 112V136H371C362 136 359 140 356 148C348 169 332 178 306 180V156C322 154 330 149 334 139C341 120 350 112 368 112Z"/><path d="M296 136H198V12L224 6V112H232V90C232 68 244 56 264 56S296 68 296 90ZM264 78C257 78 253 82 253 88S257 98 264 98 275 94 275 88 271 78 264 78Z"/><path d="M170 62V122C170 150 154 164 125 164S80 150 80 122V86H106V120C106 134 112 140 125 140S144 134 144 120V68Z"/></g><g fill="${_hex(dot)}"><circle cx="412" cy="30" r="13"/><circle cx="249" cy="30" r="13"/><circle cx="281" cy="30" r="13"/><circle cx="114" cy="58" r="13"/></g></svg>';

  @override
  Widget build(BuildContext context) {
    final colors = context.furqan;
    final dot = inkDot ? colors.ink : colors.now;
    return SvgPicture.string(
      _word ? wordSvg(colors.ink, dot) : markSvg(colors.ink, dot),
      width: size,
      height: _word ? size * 186 / 502 : size,
      semanticsLabel: label,
    );
  }
}
