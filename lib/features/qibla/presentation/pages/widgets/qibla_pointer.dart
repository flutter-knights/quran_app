import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/features/qibla/domain/utils/qibla_calculator.dart';

class QiblaPointer extends StatefulWidget {
  const QiblaPointer({
    super.key,
    required this.angle,
    required this.room,
    this.aligned = false,
  });

  final ValueListenable<double?> angle;
  final double room;
  final bool aligned;

  @override
  State<QiblaPointer> createState() => _QiblaPointerState();
}

class _QiblaPointerState extends State<QiblaPointer>
    with SingleTickerProviderStateMixin {
  late final _drawn = ValueNotifier(widget.angle.value);
  late final Ticker _ticker;
  Duration _change = Duration.zero;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_follow);
    widget.angle.addListener(_retarget);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _change = context.motion.change;
    if (_change == Duration.zero) _retarget();
  }

  @override
  void didUpdateWidget(QiblaPointer old) {
    super.didUpdateWidget(old);
    if (old.angle == widget.angle) return;
    old.angle.removeListener(_retarget);
    widget.angle.addListener(_retarget);
    _retarget();
  }

  @override
  void dispose() {
    widget.angle.removeListener(_retarget);
    _ticker.dispose();
    _drawn.dispose();
    super.dispose();
  }

  void _retarget() {
    final target = widget.angle.value;
    if (target == null || _drawn.value == null || _change == Duration.zero) {
      _ticker.stop();
      _drawn.value = target;
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _follow(Duration elapsed) {
    final target = widget.angle.value!;
    final drawn = _drawn.value!;
    final passed = (elapsed - _last).inMicroseconds / _change.inMicroseconds;
    _last = elapsed;
    final left = QiblaCalculator.shortestTurn(drawn, target);
    if (left.abs() < .1) {
      _ticker.stop();
      _drawn.value = target;
    } else {
      _drawn.value = QiblaCalculator.shortestTurn(
        0,
        drawn + left * (1 - math.exp(-3 * passed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final aligned = widget.aligned;
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _PointerPainter(
          angle: _drawn,
          room: widget.room,
          aligned: aligned,
          ground: aligned ? c.met : c.sunken,
          ink: aligned ? c.onMet : c.ink,
          aim: aligned ? c.onMet : c.ink2,
          thin: c.lineStrong,
          arrow: c.ink2,
        ),
      ),
    );
  }
}

class _PointerPainter extends CustomPainter {
  _PointerPainter({
    required this.angle,
    required this.room,
    required this.aligned,
    required this.ground,
    required this.ink,
    required this.aim,
    required this.thin,
    required this.arrow,
  }) : super(repaint: angle);

  static const _width = 390.0;
  static const _foldedHeight = 410.0;
  static const _largest = 1.25;
  static const _pivot = 226.0;
  static const _reach = 156.0;
  static const _arm = 106.0;
  static const _block = 56.0;
  static const _frame = 76.0;
  static const _half = 7.0;
  static const _corner = _half * math.sqrt2;
  static const _arrowRadius = 74.0;
  static const _foldsFrom = 100.0;

  final ValueListenable<double?> angle;
  final double room;
  final bool aligned;
  final Color ground;
  final Color ink;
  final Color aim;
  final Color thin;
  final Color arrow;

  late final _fill = Paint()..color = ink;
  late final _groundFill = Paint()..color = ground;
  late final _line = _stroke(ink, _half * 2);
  late final _gap = _stroke(ground, _half * 2 + 10);
  late final _thinLine = _stroke(thin, 3);
  late final _aimLine = _stroke(aim, 2.5);
  late final _arrowLine = _stroke(arrow, 3)
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  static Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width;

  static Offset _at(double degrees, double distance) =>
      Offset.fromDirection((degrees - 90) * math.pi / 180, distance);

  static Rect _square(Offset center, double side) =>
      Rect.fromCenter(center: center, width: side, height: side);

  @override
  void paint(Canvas canvas, Size size) {
    final turn = angle.value;
    final scale = math.min(
      _largest,
      math.min(size.width / _width, room / _foldedHeight),
    );
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2, _pivot * scale)
      ..scale((turn ?? 0) < 0 ? -scale : scale, scale)
      ..drawRect(_square(const Offset(0, -_reach), _frame), _aimLine)
      ..drawLine(
        Offset(0, size.height / scale - _pivot),
        const Offset(0, -1),
        _line,
      );
    if (turn != null) _paintTurn(canvas, turn.abs());
    canvas.restore();
  }

  void _paintTurn(Canvas canvas, double turn) {
    final toward = _at(turn, 1);
    final block = toward * _reach;
    if (!aligned) {
      canvas.drawLine(
        Offset.zero,
        const Offset(0, -_reach + _frame / 2),
        _thinLine,
      );
      _paintArrow(canvas, turn);
    }
    if (turn > _foldsFrom) {
      canvas
        ..drawLine(toward * 16, block, _gap)
        ..drawRect(_square(block, _block + 10), _groundFill);
    }
    canvas.drawLine(-toward, toward * _arm, _line);
    if (turn > 0) _paintCorner(canvas, turn, toward);
    canvas
      ..drawRect(_square(block, _block), _fill)
      ..drawRect(
        Rect.fromLTWH(
          block.dx - _block / 2,
          block.dy - _block / 2 + 13,
          _block,
          5,
        ),
        _groundFill,
      );
  }

  void _paintCorner(Canvas canvas, double turn, Offset toward) {
    final half = turn * math.pi / 360;
    final sharp = _half * math.tan(half);
    final cut = (_corner - _half * math.cos(half)) / math.sin(half);
    final length = turn > 90 ? cut : sharp;
    const foot = Offset(-_half, 0);
    final arm = _at(turn - 90, _half);
    final footTip = foot - Offset(0, length);
    final armTip = arm - toward * length;
    canvas.drawPath(
      Path()
        ..lineTo(foot.dx, foot.dy)
        ..lineTo(footTip.dx, footTip.dy)
        ..lineTo(armTip.dx, armTip.dy)
        ..lineTo(arm.dx, arm.dy)
        ..close(),
      _fill,
    );
  }

  void _paintArrow(Canvas canvas, double turn) {
    final strength = math.min((turn - 18) / 8, (178 - turn) / 12);
    if (strength <= 0) return;
    final tip = _at(turn - 7, _arrowRadius);
    final inner = _at(turn - 17, _arrowRadius - 9);
    final outer = _at(turn - 15, _arrowRadius + 10);
    _arrowLine.color = arrow.withValues(alpha: math.min(1, strength));
    canvas.drawPath(
      Path()
        ..addArc(
          Rect.fromCircle(center: Offset.zero, radius: _arrowRadius),
          -85 * math.pi / 180,
          (turn - 12) * math.pi / 180,
        )
        ..moveTo(inner.dx, inner.dy)
        ..lineTo(tip.dx, tip.dy)
        ..lineTo(outer.dx, outer.dy),
      _arrowLine,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) =>
      angle != old.angle ||
      room != old.room ||
      aligned != old.aligned ||
      ground != old.ground ||
      ink != old.ink ||
      thin != old.thin;
}
