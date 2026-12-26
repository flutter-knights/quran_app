import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';

class BearingLine extends StatelessWidget {
  const BearingLine({super.key, required this.bearing});

  final double bearing;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final s = PendingS.of(context);
    return CustomPaint(
      size: Size.infinite,
      painter: _BearingPainter(
        bearing: bearing,
        name: s.times_qibla,
        sides: [
          s.qibla_north,
          s.qibla_east,
          s.qibla_south,
          s.qibla_west,
          s.qibla_north,
        ],
        style: AppType.label.copyWith(
          color: c.ink,
          fontWeight: FontWeight.w600,
        ),
        scaler: MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: TextRole.tab.maxScale),
        direction: Directionality.of(context),
        ink: c.ink,
        thin: c.lineStrong,
        ground: c.page,
      ),
    );
  }
}

class _BearingPainter extends CustomPainter {
  const _BearingPainter({
    required this.bearing,
    required this.name,
    required this.sides,
    required this.style,
    required this.scaler,
    required this.direction,
    required this.ink,
    required this.thin,
    required this.ground,
  });

  static const _width = 390.0;
  static const _height = 170.0;
  static const _start = 24.0;
  static const _length = 342.0;
  static const _line = 118.0;
  static const _block = 56.0;

  final double bearing;
  final String name;
  final List<String> sides;
  final TextStyle style;
  final TextScaler scaler;
  final TextDirection direction;
  final Color ink;
  final Color thin;
  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / _width, size.height / _height);
    final thinLine = Paint()
      ..color = thin
      ..strokeWidth = 3;
    final fill = Paint()..color = ink;
    canvas
      ..translate(
        (size.width - _width * scale) / 2,
        (size.height - _height * scale) / 2,
      )
      ..scale(scale)
      ..drawLine(
        const Offset(_start, _line),
        const Offset(_start + _length, _line),
        thinLine,
      );
    for (final (i, side) in sides.indexed) {
      final x = _start + _length * i / 4;
      canvas.drawLine(Offset(x, _line), Offset(x, _line - 14), thinLine);
      _paintWord(canvas, side, x + const [10, 0, 0, 0, -10][i], 128);
    }
    final end = _start + _length * bearing / 360;
    final left = (end - _block / 2).clamp(0, _width - _block).toDouble();
    canvas
      ..drawRect(Rect.fromLTRB(_start, 110.5, end, 119.5), fill)
      ..drawRect(Rect.fromLTWH(left, 54.5, _block, _block), fill)
      ..drawRect(Rect.fromLTWH(left, 66.5, _block, 5), Paint()..color = ground);
    _paintWord(canvas, name, end, 48, above: true);
  }

  void _paintWord(
    Canvas canvas,
    String word,
    double x,
    double y, {
    bool above = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: style),
      textDirection: direction,
      textScaler: scaler,
    )..layout();
    final left = (x - painter.width / 2).clamp(6.0, _width - 6 - painter.width);
    painter
      ..paint(canvas, Offset(left, above ? y - painter.height : y))
      ..dispose();
  }

  @override
  bool shouldRepaint(_BearingPainter old) =>
      bearing != old.bearing ||
      name != old.name ||
      style != old.style ||
      scaler != old.scaler ||
      thin != old.thin ||
      ground != old.ground;
}
