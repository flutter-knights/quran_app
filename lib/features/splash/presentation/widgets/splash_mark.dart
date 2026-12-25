import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/line/brand_mark.dart';

class SplashMark extends StatelessWidget {
  const SplashMark({super.key, this.drawn = 1, this.inkDot = false});

  static const height = 106.0;

  final double drawn;
  final bool inkDot;

  @override
  Widget build(BuildContext context) {
    final colors = context.furqan;
    return Semantics(
      label: BrandMark.label,
      image: true,
      child: CustomPaint(
        size: const Size(double.infinity, height),
        painter: SplashMarkPainter(
          drawn: drawn,
          ink: colors.ink,
          dot: inkDot ? colors.ink : colors.now,
        ),
      ),
    );
  }
}

class SplashMarkPainter extends CustomPainter {
  const SplashMarkPainter({
    required this.drawn,
    required this.ink,
    required this.dot,
  });

  final double drawn;
  final Color ink;
  final Color dot;

  static final _arch = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(64, 130)
    ..lineTo(64, 100)
    ..cubicTo(64, 78, 78, 66, 100, 66)
    ..cubicTo(122, 66, 136, 78, 136, 100)
    ..lineTo(136, 130)
    ..close()
    ..moveTo(100, 88)
    ..cubicTo(92, 88, 88, 92, 88, 99)
    ..cubicTo(88, 106, 92, 110, 100, 110)
    ..cubicTo(108, 110, 112, 106, 112, 99)
    ..cubicTo(112, 92, 108, 88, 100, 88)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.height / 200;
    final line = AppMotion.standard.transform((drawn / .75).clamp(0, 1));
    final fall = AppMotion.enter.transform(((drawn - .6) / .4).clamp(0, 1));
    final base = Paint()..color = ink;
    final left = (size.width - size.height) / 2;
    canvas
      ..drawRect(
        Rect.fromLTRB(
          size.width * (1 - line),
          126 * unit,
          size.width,
          152 * unit,
        ),
        base,
      )
      ..drawRect(
        Rect.fromLTRB(left, 126 * unit, left + size.height, 152 * unit),
        base,
      )
      ..save()
      ..translate(left, 0)
      ..scale(unit)
      ..drawPath(_arch, base)
      ..restore();
    if (fall == 0) return;
    canvas.drawCircle(
      Offset(size.width / 2, (38 - 60 * (1 - fall)) * unit),
      15 * unit,
      Paint()..color = dot.withValues(alpha: dot.a * fall),
    );
  }

  @override
  bool shouldRepaint(SplashMarkPainter old) =>
      drawn != old.drawn || ink != old.ink || dot != old.dot;
}
