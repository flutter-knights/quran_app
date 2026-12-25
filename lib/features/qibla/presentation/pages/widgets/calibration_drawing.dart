import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class CalibrationDrawing extends StatelessWidget {
  const CalibrationDrawing({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return CustomPaint(
      size: Size.infinite,
      painter: _LoopsPainter(ink: c.ink, thin: c.lineStrong, ground: c.sunken),
    );
  }
}

class _LoopsPainter extends CustomPainter {
  const _LoopsPainter({
    required this.ink,
    required this.thin,
    required this.ground,
  });

  static const _width = 390.0;
  static const _height = 330.0;

  static final _loops = Path()
    ..moveTo(195, 182)
    ..cubicTo(240, 92, 345, 92, 345, 182)
    ..cubicTo(345, 272, 240, 272, 195, 182)
    ..cubicTo(150, 92, 45, 92, 45, 182)
    ..cubicTo(45, 272, 150, 272, 195, 182);

  static final _done = () {
    final whole = _loops.computeMetrics().first;
    return whole.extractPath(0, whole.length * .375);
  }();

  static final _phone = Rect.fromCenter(
    center: const Offset(270, 249.5),
    width: 48,
    height: 84,
  );

  final Color ink;
  final Color thin;
  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / _width, size.height / _height);
    final line = Paint()..style = PaintingStyle.stroke;
    canvas
      ..translate((size.width - _width * scale) / 2, 0)
      ..scale(scale)
      ..drawPath(
        _loops,
        line
          ..color = thin
          ..strokeWidth = 3,
      )
      ..drawPath(
        _done,
        line
          ..color = ink
          ..strokeWidth = 9,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(_phone, const Radius.circular(9)),
        Paint()..color = ink,
      )
      ..drawRRect(
        RRect.fromLTRBR(252, 215.5, 288, 279.5, const Radius.circular(2)),
        Paint()..color = ground,
      );
  }

  @override
  bool shouldRepaint(_LoopsPainter old) =>
      ink != old.ink || thin != old.thin || ground != old.ground;
}
