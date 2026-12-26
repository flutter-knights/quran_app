import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/line/fasil_flag.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/settings/presentation/utils/haptics.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_index.dart';

typedef LineFlag = ({
  String name,
  int page,
  Color color,
  Color onColor,
  VoidCallback onTap,
});

double pageFraction(int page) => (page - 1) / 603;

int pageAtFraction(
  double fraction, {
  Iterable<int> catches = const [],
  double reach = 0,
}) {
  final f = fraction.clamp(0.0, 1.0);
  int? caught;
  for (final page in catches) {
    final gap = (pageFraction(page) - f).abs();
    if (gap <= reach &&
        (caught == null || gap < (pageFraction(caught) - f).abs())) {
      caught = page;
    }
  }
  return caught ?? 1 + (f * 603).round();
}

class MushafLine extends StatelessWidget {
  const MushafLine({
    super.key,
    required this.page,
    required this.flags,
    required this.spoken,
    required this.onMove,
    required this.onRelease,
    required this.onStep,
  });

  final int page;
  final List<LineFlag> flags;
  final String Function(int page) spoken;
  final ValueChanged<int> onMove;
  final ValueChanged<Offset> onRelease;
  final ValueChanged<int> onStep;

  static const _base = 44.0;
  static const _flagTop = 60.0;
  static const _rowStep = 30.0;
  static const _catch = 5.0;

  double _flagWidth(BuildContext context, String name) {
    final painter = TextPainter(
      text: TextSpan(
        text: name,
        style: AppType.tab.copyWith(fontWeight: FontWeight.w700),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(
        context,
      ).clamp(maxScaleFactor: TextRole.tab.maxScale),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return math.max(52, width + 26);
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    Widget end(int page) => Padding(
      padding: const EdgeInsets.only(top: 33),
      child: AppText(
        page.toLocalized(context),
        role: TextRole.caption,
        weight: FontWeight.w600,
        color: c.ink2,
      ),
    );
    final sorted = [...flags]..sort((a, b) => a.page.compareTo(b.page));
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          ExcludeSemantics(child: end(1)),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final width = box.maxWidth;
                double x(int page) => pageFraction(page) * width;
                final placed =
                    <({LineFlag flag, double at, double w, int row})>[];
                for (final flag in sorted) {
                  final w = _flagWidth(context, flag.name);
                  final at = math.min(x(flag.page), width + 40 - w);
                  final clashes = placed.any(
                    (p) => p.row == 0 && at < p.at + p.w + 4,
                  );
                  placed.add((
                    flag: flag,
                    at: at,
                    w: w,
                    row: !clashes
                        ? 0
                        : placed.any((p) => p.row == 1 && at < p.at + p.w + 4)
                        ? 2
                        : 1,
                  ));
                }
                final rows = placed.isEmpty
                    ? 0
                    : placed.map((p) => p.row).reduce(math.max);
                int at(Offset local) => pageAtFraction(
                  (rtl ? width - local.dx : local.dx) / width,
                  catches: MushafIndex.juzPages.followedBy(
                    flags.map((f) => f.page),
                  ),
                  reach: _catch / width,
                );
                void move(Offset local) {
                  final next = at(local);
                  if (next == page) return;
                  if (MushafIndex.juzPages.contains(next)) {
                    buzz(context, HapticFeedback.selectionClick);
                  }
                  onMove(next);
                }

                return SizedBox(
                  height: placed.isEmpty ? 66 : 98 + rows * _rowStep,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 0,
                        right: 0,
                        top: 8,
                        height: 50,
                        child: Semantics(
                          slider: true,
                          label: s.index_line,
                          value: spoken(page),
                          increasedValue: spoken(math.min(604, page + 1)),
                          decreasedValue: spoken(math.max(1, page - 1)),
                          onIncrease: () => onStep(math.min(604, page + 1)),
                          onDecrease: () => onStep(math.max(1, page - 1)),
                          child: GestureDetector(
                            key: const ValueKey('mushaf-line'),
                            behavior: HitTestBehavior.opaque,
                            excludeFromSemantics: true,
                            onHorizontalDragStart: (d) => move(d.localPosition),
                            onHorizontalDragUpdate: (d) =>
                                move(d.localPosition),
                            onHorizontalDragEnd: (d) =>
                                onRelease(d.globalPosition),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _LinePainter(
                              page: page,
                              rtl: rtl,
                              ink: c.ink,
                              thin: c.lineStrong,
                              ground: c.raised,
                              poles: [
                                for (final p in placed)
                                  (
                                    page: p.flag.page,
                                    color: p.flag.color,
                                    end: _flagTop + p.row * _rowStep + 13,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      for (final p in placed)
                        PositionedDirectional(
                          start: p.at,
                          top: _flagTop + p.row * _rowStep - 22,
                          child: Semantics(
                            button: true,
                            label: s.index_flag(
                              p.flag.name,
                              p.flag.page.toLocalized(context),
                            ),
                            excludeSemantics: true,
                            onTap: p.flag.onTap,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: p.flag.onTap,
                              child: Padding(
                                padding: const EdgeInsets.only(top: 22),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 52,
                                  ),
                                  child: FasilFlag(
                                    name: p.flag.name,
                                    color: p.flag.color,
                                    onColor: p.flag.onColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          ExcludeSemantics(child: end(604)),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter({
    required this.page,
    required this.rtl,
    required this.ink,
    required this.thin,
    required this.ground,
    required this.poles,
  });

  final int page;
  final bool rtl;
  final Color ink;
  final Color thin;
  final Color ground;
  final List<({int page, Color color, double end})> poles;

  @override
  void paint(Canvas canvas, Size size) {
    const base = MushafLine._base;
    double x(int page) {
      final at = pageFraction(page) * size.width;
      return rtl ? size.width - at : at;
    }

    void bar(double a, double b, double height, Color color) => canvas.drawRect(
      Rect.fromLTRB(math.min(a, b), base - height, math.max(a, b), base),
      Paint()..color = color,
    );
    bar(0, size.width, 3, thin);
    bar(x(1), x(page), 9, ink);
    for (final tooth in MushafIndex.juzPages) {
      final past = tooth <= page;
      final half = past ? 1.5 : 1.0;
      bar(x(tooth) - half, x(tooth) + half, past ? 16 : 14, past ? ink : thin);
    }
    for (final pole in poles) {
      canvas.drawRect(
        Rect.fromLTRB(x(pole.page) - 1, base - 16, x(pole.page) + 1, pole.end),
        Paint()..color = pole.color,
      );
    }
    final center = Offset(x(page), base - 4);
    canvas
      ..drawCircle(center, 13, Paint()..color = ground)
      ..drawCircle(
        center,
        9.5,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7,
      );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      page != old.page ||
      rtl != old.rtl ||
      ink != old.ink ||
      poles.length != old.poles.length ||
      [for (final (i, p) in poles.indexed) p == old.poles[i]].contains(false);
}
