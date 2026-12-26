import 'package:flutter/material.dart';

class LineTabIndicator extends Decoration {
  const LineTabIndicator({required this.color});

  final Color color;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _LineTabPainter(color);
}

class _LineTabPainter extends BoxPainter {
  _LineTabPainter(Color color) : _paint = Paint()..color = color;

  final Paint _paint;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    canvas.drawRect(
      Rect.fromLTWH(offset.dx, offset.dy + size.height - 5, size.width, 8),
      _paint,
    );
  }
}

class LineTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  const LineTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) => Rect.fromLTWH(
    offset.dx + RingThumbShape.radius,
    offset.dy + (parentBox.size.height - 8) / 2,
    parentBox.size.width - RingThumbShape.radius * 2,
    8,
  );

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
  }) {
    final rect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
    );
    Paint paint(Color? off, Color? on) =>
        Paint()
          ..color = ColorTween(begin: off, end: on).evaluate(enableAnimation)!;
    final thin = Rect.fromCenter(
      center: rect.center,
      width: rect.width,
      height: 2,
    );
    final rtl = textDirection == TextDirection.rtl;
    context.canvas
      ..drawRect(
        thin,
        paint(
          sliderTheme.disabledInactiveTrackColor,
          sliderTheme.inactiveTrackColor,
        ),
      )
      ..drawRect(
        Rect.fromLTRB(
          rtl ? thumbCenter.dx : rect.left,
          rect.top,
          rtl ? rect.right : thumbCenter.dx,
          rect.bottom,
        ),
        paint(
          sliderTheme.disabledActiveTrackColor,
          sliderTheme.activeTrackColor,
        ),
      );
  }
}

class RingThumbShape extends SliderComponentShape {
  const RingThumbShape({required this.fill});

  final Color fill;

  static const radius = 12.0;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.fromRadius(radius);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final ring = ColorTween(
      begin: sliderTheme.disabledThumbColor,
      end: sliderTheme.thumbColor,
    ).evaluate(enableAnimation)!;
    context.canvas
      ..drawCircle(center, radius, Paint()..color = ring)
      ..drawCircle(center, radius - 7, Paint()..color = fill);
  }
}
