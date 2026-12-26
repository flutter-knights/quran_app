import 'dart:math' as math;
import 'dart:ui';

const double _unitHeight = 101;
const double _midY = _unitHeight / 2;
const double _stroke = 1.8;
const double _large = 39.2;
const double _small = 31;
const double _gap = 7;
const double _eye = 21;
const double _corner = 20.5;
const double _crossing = 31.6;
const double _tint = 1 / 15;
const double _panel = 207;
const _plate = Offset(_panel + _small, _midY);
const _rosette = Offset(_panel - _large, _midY);
const _capsule = Offset(_panel - 2 * _large - _small, _midY);
const _eyeCentre = Offset(_panel - 2 * _large - _small - 25.5, _midY);

void paintSurahFrame(Canvas canvas, Rect rect, Color color) {
  final k = rect.height / _unitHeight;
  final w = rect.width / k;
  final line = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = _stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final frame = RRect.fromLTRBR(
    _stroke / 2,
    _stroke / 2,
    w - _stroke / 2,
    _unitHeight - _stroke / 2,
    const Radius.circular(7),
  );
  final plate = _platePath(w - _plate.dx);

  canvas.save();
  canvas.translate(rect.left, rect.top);
  canvas.scale(k);
  canvas.drawPath(
    Path.combine(PathOperation.difference, Path()..addRRect(frame), plate),
    Paint()..color = color.withValues(alpha: color.a * _tint),
  );
  canvas.drawRRect(frame, line);
  canvas.drawPath(plate, line);
  _side(canvas, line);
  canvas.translate(w, 0);
  canvas.scale(-1, 1);
  _side(canvas, line);
  canvas.restore();
}

Path _platePath(double right) {
  final left = _plate.dx;
  const cut = _large - _small;
  const round = Radius.circular(_small);
  return Path()
    ..moveTo(left + cut, _midY - _large)
    ..lineTo(right - cut, _midY - _large)
    ..lineTo(right, _midY - _small)
    ..arcToPoint(Offset(right, _midY + _small), radius: round)
    ..lineTo(right - cut, _midY + _large)
    ..lineTo(left + cut, _midY + _large)
    ..lineTo(left, _midY + _small)
    ..arcToPoint(Offset(left, _midY - _small), radius: round)
    ..close();
}

void _side(Canvas canvas, Paint line) {
  canvas.drawPath(_belt(), line);
  _spandrels(canvas, line);
  _ribbon(canvas, line);
  _flower(canvas, line);
  _crescent(canvas, line);
  _almond(canvas, line);
}

Path _belt() => Path()
  ..moveTo(_corner - 9.4, _midY - _large)
  ..lineTo(_rosette.dx, _midY - _large)
  ..arcToPoint(
    _rosette.translate(0, _large),
    radius: const Radius.circular(_large),
  )
  ..lineTo(_corner - 9.4, _midY + _large);

void _spandrels(Canvas canvas, Paint line) {
  const reach = _large + 8;
  final span = _plate.dx - _rosette.dx;
  final x = (span * span + reach * reach - _large * _large) / (2 * span);
  final apex = Offset(_rosette.dx + x, _across(reach, x));
  for (final up in const [true, false]) {
    double y(double d) => up ? _midY - d : _midY + d;
    canvas.drawPath(
      Path()
        ..moveTo(_plate.dx, y(_large))
        ..lineTo(_rosette.dx + _across(reach, _large), y(_large))
        ..arcToPoint(
          Offset(apex.dx, y(apex.dy)),
          radius: const Radius.circular(reach),
          clockwise: up,
        )
        ..arcToPoint(
          Offset(_plate.dx, y(_large)),
          radius: const Radius.circular(_large),
          clockwise: up,
        ),
      line,
    );
    _ring(canvas, line, _panel + 1.6, y(34));
  }
}

void _ribbon(Canvas canvas, Paint line) {
  final around = Rect.fromCircle(center: _rosette, radius: _large);
  final capsule = Rect.fromCircle(center: _capsule, radius: _small);
  final outside = Rect.fromCircle(center: _capsule, radius: _small + _gap);
  final notch = _capsule.dx + _across(_small + _gap, _small);
  final rise = math.asin(_small / (_small + _gap));
  final fall = math.pi - math.asin(_small / _large);
  canvas
    ..drawPath(
      Path()
        ..moveTo(notch, _midY - _small)
        ..arcTo(around, -fall, fall - math.pi, false)
        ..arcTo(capsule, 0, math.pi / 2, false)
        ..lineTo(_corner, _midY + _small),
      line,
    )
    ..drawPath(
      Path()
        ..moveTo(_corner, _midY - _small)
        ..arcTo(capsule, -math.pi / 2, math.pi * 0.31, false),
      line,
    )
    ..drawPath(
      Path()
        ..addArc(around, math.pi - 0.46, 0.46 + fall - math.pi)
        ..lineTo(notch, _midY + _small)
        ..arcTo(outside, rise, -0.3, false),
      line,
    )
    ..drawArc(outside, -rise, 0.3, false, line);
}

void _flower(Canvas canvas, Paint line) {
  final petal = Path()
    ..moveTo(5.2, 0)
    ..cubicTo(9, -5.6, 18, -5.6, 23.6, 0)
    ..cubicTo(18, 5.6, 9, 5.6, 5.2, 0)
    ..close();
  canvas
    ..drawCircle(_rosette, _small, line)
    ..drawCircle(_rosette, 5.2, line);
  for (var i = 0; i < 8; i++) {
    canvas
      ..save()
      ..translate(_rosette.dx, _rosette.dy)
      ..rotate(i * math.pi / 4)
      ..drawPath(petal, line)
      ..rotate(math.pi / 8);
    _ring(canvas, line, 22.8, 0);
    canvas.restore();
  }
}

void _crescent(Canvas canvas, Paint line) {
  final horn = _capsule.dx - 4;
  canvas.drawPath(
    Path()
      ..moveTo(horn, _midY - 22)
      ..arcToPoint(
        Offset(horn, _midY + 22),
        radius: const Radius.circular(22.4),
        largeArc: true,
      )
      ..arcToPoint(
        Offset(horn, _midY - 22),
        radius: const Radius.circular(28),
        clockwise: false,
      )
      ..close(),
    line,
  );
  _ring(canvas, line, _capsule.dx + 12.2, _midY - 8);
  _ring(canvas, line, _capsule.dx + 14.2, _midY);
  _ring(canvas, line, _capsule.dx + 12.2, _midY + 8);
}

void _almond(Canvas canvas, Paint line) {
  canvas
    ..drawPath(
      Path()
        ..moveTo(_corner, _midY - _small)
        ..cubicTo(20.8, 30.5, 25.6, 43.7, _crossing, _midY)
        ..cubicTo(40.5, 60.6, 54, _midY + _eye, _eyeCentre.dx, _midY + _eye)
        ..arcToPoint(
          _eyeCentre.translate(0, -_eye),
          radius: const Radius.circular(_eye),
          clockwise: false,
        )
        ..cubicTo(54, _midY - _eye, 40.5, 40.4, _crossing, _midY)
        ..cubicTo(25.6, 57.3, 20.8, 70.5, _corner, _midY + _small),
      line,
    )
    ..drawCircle(_eyeCentre, 11, line)
    ..drawArc(
      Rect.fromCircle(center: _eyeCentre.translate(6, 0), radius: 26),
      math.pi - 0.42,
      0.84,
      false,
      line,
    )
    ..drawPath(
      Path()
        ..moveTo(_corner - 9.4, _midY - 30)
        ..lineTo(_corner - 9.4, _midY + 30)
        ..moveTo(_corner - 9.4, _midY - 24)
        ..quadraticBezierTo(_corner - 7, _midY - 9, _corner, _midY)
        ..quadraticBezierTo(_corner - 7, _midY + 9, _corner - 9.4, _midY + 24),
      line,
    );
  _ring(canvas, line, _eyeCentre.dx, _midY);
  _ring(canvas, line, _eyeCentre.dx - 28.5, _midY);
  for (final side in const [-1, 1]) {
    double y(double d) => _midY + side * d;
    canvas.drawPath(
      Path()
        ..moveTo(27.7, y(24.8))
        ..quadraticBezierTo(28.9, y(17), 31.8, y(12))
        ..cubicTo(39.7, y(18.9), 47.8, y(23.5), 58.3, y(25.2)),
      line,
    );
    _ring(canvas, line, _corner + 15, y(23.6));
    _ring(canvas, line, _capsule.dx - 11, y(23.6));
  }
}

double _across(double radius, double height) =>
    math.sqrt(radius * radius - height * height);

void _ring(Canvas canvas, Paint line, double x, double y) =>
    canvas.drawCircle(Offset(x, y), 2.2, line);
