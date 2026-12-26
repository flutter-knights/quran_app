import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';

class ReelTimeLine extends StatelessWidget {
  const ReelTimeLine({super.key, required this.at, this.teeth});

  final double at;
  final List<double>? teeth;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return ExcludeSemantics(
      child: TweenAnimationBuilder(
        tween: Tween(end: at),
        duration: context.motion.change,
        curve: AppMotion.standard,
        builder: (context, at, _) => CustomPaint(
          size: Size(double.infinity, teeth == null ? 8 : 26),
          painter: _TimeLinePainter(
            at: at,
            teeth: teeth,
            ink: c.ink,
            thin: c.lineStrong,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

class _TimeLinePainter extends CustomPainter {
  const _TimeLinePainter({
    required this.at,
    required this.teeth,
    required this.ink,
    required this.thin,
    required this.rtl,
  });

  final double at;
  final List<double>? teeth;
  final Color ink;
  final Color thin;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    void bar(double from, double to, double height, Color color) {
      canvas.drawRect(
        Rect.fromLTRB(
          rtl ? size.width - to : from,
          size.height - height,
          rtl ? size.width - from : to,
          size.height,
        ),
        Paint()..color = color,
      );
    }

    final teeth = this.teeth;
    bar(0, size.width, 2, thin);
    if (teeth != null) bar(size.width - 2, size.width, 16, thin);
    bar(0, size.width * at, 8, ink);
    for (final tooth in teeth ?? const <double>[]) {
      bar(size.width * tooth - 3, size.width * tooth, 16, ink);
    }
  }

  @override
  bool shouldRepaint(_TimeLinePainter old) =>
      at != old.at ||
      teeth != old.teeth ||
      ink != old.ink ||
      thin != old.thin ||
      rtl != old.rtl;
}
