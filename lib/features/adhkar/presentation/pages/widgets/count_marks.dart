import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../config/theme/theme_context.dart';

class CountMarks extends StatelessWidget {
  const CountMarks({super.key, required this.total, required this.count});

  final int total;
  final int count;

  static const _large = 7;
  static const _hundred = 100;

  bool get _done => count >= total;

  @override
  Widget build(BuildContext context) {
    if (total <= _large) return _paint(context, total, count, columns: total);
    if (total != _hundred) {
      return _paint(
        context,
        total,
        count,
        columns: switch (total) {
          33 => 11,
          34 => 17,
          _ => math.min(total, 10),
        },
      );
    }
    final tens = _done
        ? 10
        : count == 0
        ? 0
        : (count - 1) ~/ 10;
    final ones = _done
        ? 10
        : count == 0
        ? 0
        : (count - 1) % 10 + 1;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 18,
      children: [
        _Tens(filled: tens, done: _done),
        _paint(context, 10, ones, columns: 10),
      ],
    );
  }

  Widget _paint(
    BuildContext context,
    int total,
    int count, {
    required int columns,
  }) {
    final c = context.furqan;
    final large = this.total <= _large;
    final rows = (total / columns).ceil();
    final dot = large ? 36.0 : 13.0;
    final gap = large ? 0.0 : 10.0;
    return LayoutBuilder(
      builder: (context, box) => TweenAnimationBuilder(
        key: ValueKey(count),
        tween: Tween(begin: .4, end: 1.0),
        duration: context.motion.press,
        curve: AppMotion.enter,
        builder: (context, pop, _) => CustomPaint(
          size: Size(
            large
                ? math.min(box.maxWidth, total * 36 + (total - 1) * 28)
                : box.maxWidth,
            rows * dot + (rows - 1) * gap + (large ? 0 : 4),
          ),
          painter: _DotsPainter(
            total: total,
            count: count,
            columns: columns,
            dot: dot,
            pop: pop,
            done: _done,
            full: _done ? c.onMet : c.ink,
            open: c.lineStrong,
            now: c.now,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}

class _Tens extends StatelessWidget {
  const _Tens({required this.filled, required this.done});

  final int filled;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Row(
      spacing: 6,
      children: [
        for (var i = 0; i < 10; i++)
          Expanded(
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: i >= filled
                    ? null
                    : done
                    ? c.onMet
                    : c.ink,
                border: i < filled
                    ? null
                    : Border.all(color: c.lineStrong, width: 1.5),
              ),
            ),
          ),
      ],
    );
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter({
    required this.total,
    required this.count,
    required this.columns,
    required this.dot,
    required this.pop,
    required this.done,
    required this.full,
    required this.open,
    required this.now,
    required this.rtl,
  });

  final int total;
  final int count;
  final int columns;
  final double dot;
  final double pop;
  final bool done;
  final Color full;
  final Color open;
  final Color now;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final large = dot > 20;
    final cell = large
        ? (size.width - dot) / math.max(1, columns - 1)
        : size.width / columns;
    final inset = large ? dot / 2 : cell / 2;
    final rowHeight = dot + 10;
    final radius = dot / 2;
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = large ? 2.5 : 2
      ..color = open;
    for (var i = 0; i < total; i++) {
      final along = inset + i % columns * cell;
      final at = Offset(
        rtl ? size.width - along : along,
        radius + (large ? 0 : 2) + i ~/ columns * rowHeight,
      );
      final latest = i == count - 1 && !done;
      if (i >= count || latest && large) {
        canvas.drawCircle(at, radius - ring.strokeWidth / 2, ring);
      }
      if (i < count && !latest) {
        canvas.drawCircle(at, radius, Paint()..color = full);
      }
      if (latest) {
        canvas.drawCircle(
          at,
          (large ? 8 : radius * 1.2) * pop,
          Paint()..color = now,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) =>
      count != old.count ||
      total != old.total ||
      pop != old.pop ||
      done != old.done ||
      full != old.full ||
      open != old.open ||
      now != old.now ||
      rtl != old.rtl;
}
