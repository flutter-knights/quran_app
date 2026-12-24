import 'package:flutter/rendering.dart';

class StrandPainter extends CustomPainter {
  const StrandPainter({
    required this.counted,
    required this.total,
    required this.line,
    required this.ink,
    required this.fill,
    required this.towardsStart,
  });

  final double counted;
  final int total;
  final Color line;
  final Color ink;
  final Color fill;
  final double towardsStart;

  static const _gap = 76.0;
  static const _sag = 26.0;

  bool get _isLarge => total <= 4;
  double get _radius => _isLarge ? 15 : 9;
  double get _pitch => _isLarge ? 38 : 24;
  double get _edge => _gap / 2 + _radius;

  double _place(double lead) => lead >= 1
      ? _edge + (lead - 1) * _pitch
      : lead <= 0
      ? -_edge + lead * _pitch
      : _edge * (2 * lead - 1);

  @override
  void paint(Canvas canvas, Size size) {
    final half = size.width / 2;
    final low = size.height - _radius - 2;
    final sag = _sag.clamp(0.0, (low - _radius).clamp(0.0, _sag));
    double y(double x) => low - sag * (x / half) * (x / half);
    Offset at(double x) => Offset(half + towardsStart * x, y(x));

    canvas.clipRect(Offset.zero & size);
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      Path()
        ..moveTo(0, low - sag)
        ..quadraticBezierTo(half, low + sag, size.width, low - sag),
      stroke,
    );
    for (var bead = 0; bead < total; bead++) {
      final x = _place(counted - bead);
      if (x.abs() > half + _radius) continue;
      if (bead > 0 && bead % 10 == 0) {
        final mark = x + _pitch / 2;
        if (mark.abs() > _edge) {
          canvas.drawLine(
            at(mark) - const Offset(0, 12),
            at(mark) + const Offset(0, 12),
            stroke,
          );
        }
      }
      final isCounted = counted - bead >= 0.5;
      canvas.drawCircle(
        at(x),
        _radius,
        Paint()..color = isCounted ? ink : fill,
      );
      if (!isCounted) canvas.drawCircle(at(x), _radius, stroke);
    }
  }

  @override
  bool shouldRepaint(StrandPainter old) =>
      old.counted != counted ||
      old.total != total ||
      old.line != line ||
      old.ink != ink ||
      old.fill != fill ||
      old.towardsStart != towardsStart;
}
