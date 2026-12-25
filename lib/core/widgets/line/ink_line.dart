import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class InkLine extends StatelessWidget {
  const InkLine({
    super.key,
    this.at,
    this.ticks = const [],
    this.dot = true,
    this.lite = false,
    this.label,
  });

  final double? at;
  final List<double> ticks;
  final bool dot;
  final bool lite;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.furqan;
    final line = TweenAnimationBuilder(
      tween: Tween(end: at ?? 0.0),
      duration: context.motion.change,
      curve: AppMotion.standard,
      builder: (context, value, _) => CustomPaint(
        size: Size(double.infinity, lite ? 22 : 38),
        painter: InkLinePainter(
          at: at == null ? null : value,
          ticks: ticks,
          dot: dot && at != null,
          lite: lite,
          ink: colors.ink,
          thin: colors.lineStrong,
          now: colors.now,
          rtl: Directionality.of(context) == TextDirection.rtl,
        ),
      ),
    );
    return label == null
        ? ExcludeSemantics(child: line)
        : Semantics(label: label, container: true, child: line);
  }
}

class InkLinePainter extends CustomPainter {
  const InkLinePainter({
    required this.at,
    required this.ticks,
    required this.dot,
    required this.lite,
    required this.ink,
    required this.thin,
    required this.now,
    required this.rtl,
  });

  final double? at;
  final List<double> ticks;
  final bool dot;
  final bool lite;
  final Color ink;
  final Color thin;
  final Color now;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final past = at ?? 0;
    final base = size.height;
    final inkPaint = Paint()..color = ink;
    final thinPaint = Paint()..color = thin;
    double x(double f) => (rtl ? 1 - f : f) * size.width;
    void bar(double from, double to, double height, Paint paint) =>
        canvas.drawRect(
          Rect.fromLTRB(
            rtl ? x(to) : x(from),
            base - height,
            rtl ? x(from) : x(to),
            base,
          ),
          paint,
        );

    bar(0, 1, lite ? 2 : 3, thinPaint);
    if (past > 0) bar(0, past, lite ? 6 : 9, inkPaint);
    for (final tick in ticks) {
      final isPast = at != null && tick <= past;
      final cx = x(tick);
      if (lite) {
        canvas.drawRect(
          Rect.fromLTRB(cx - 1, base - (isPast ? 10 : 8), cx + 1, base),
          isPast ? inkPaint : thinPaint,
        );
      } else if (isPast) {
        canvas.drawPath(
          Path()
            ..moveTo(cx - 4.5, base - 17)
            ..lineTo(cx + 4.5, base - 20)
            ..lineTo(cx + 4.5, base)
            ..lineTo(cx - 4.5, base)
            ..close(),
          inkPaint,
        );
      } else {
        canvas.drawRect(
          Rect.fromLTRB(cx - 1.5, base - 14, cx + 1.5, base),
          thinPaint,
        );
      }
    }
    if (dot && at != null) {
      canvas.drawCircle(
        Offset(x(past), base - (lite ? 15 : 31)),
        lite ? 6 : 7,
        Paint()..color = now,
      );
    }
  }

  @override
  bool shouldRepaint(InkLinePainter old) =>
      at != old.at ||
      ticks != old.ticks ||
      dot != old.dot ||
      ink != old.ink ||
      thin != old.thin ||
      now != old.now ||
      rtl != old.rtl;
}

class SegmentLine extends StatelessWidget {
  const SegmentLine({
    super.key,
    required this.count,
    required this.done,
    this.now,
    this.height = 6,
    this.label,
  });

  final int count;
  final int done;
  final int? now;
  final double height;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.furqan;
    final line = Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: i == now
                    ? colors.now
                    : i < done
                    ? colors.ink
                    : null,
                border: i == now || i < done
                    ? null
                    : Border.all(color: colors.lineStrong),
              ),
            ),
          ),
        ],
      ],
    );
    return label == null
        ? ExcludeSemantics(child: line)
        : Semantics(label: label, container: true, child: line);
  }
}
