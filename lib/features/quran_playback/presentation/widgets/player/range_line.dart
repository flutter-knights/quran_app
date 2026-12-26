import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';

const _window = 11;
const _margin = 28.0;
const _baseline = 24.0;

class RangeLine extends StatefulWidget {
  const RangeLine({super.key, required this.draft, required this.onChanged});

  final RangeDraft draft;
  final ValueChanged<RangeDraft> onChanged;

  @override
  State<RangeLine> createState() => _RangeLineState();
}

class _RangeLineState extends State<RangeLine> {
  late double _first = _around(widget.draft);
  Timer? _scroll;
  double _pointer = 0;
  bool _dragsEnd = false;
  bool _changing = false;
  RangeDraft? _sent;

  int get _count => RangeDraft.lastAyahOf(widget.draft.start.surah).ayah;
  int get _steps => math.min(_window, _count) - 1;
  double get _lastFirst => (_count - _steps).toDouble();

  double _around(RangeDraft draft) {
    final start = draft.start.ayah;
    final length = draft.end.ayah - start;
    final spare = _steps - length;
    final lead = spare < 0 ? 1 : math.min(spare, (spare / 2).ceil() + 1);
    return (start - lead).clamp(1, _lastFirst).toDouble();
  }

  @override
  void didUpdateWidget(RangeLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    final moved =
        widget.draft.start != oldWidget.draft.start ||
        widget.draft.end != oldWidget.draft.end;
    if (moved && widget.draft != _sent) _first = _around(widget.draft);
  }

  @override
  void dispose() {
    _scroll?.cancel();
    super.dispose();
  }

  void _move(int ayah) {
    final draft = widget.draft;
    final to = ayah.clamp(1, _count);
    if (_dragsEnd && to < draft.start.ayah) _dragsEnd = false;
    if (!_dragsEnd && to > draft.end.ayah) _dragsEnd = true;
    final next = _dragsEnd ? draft.withEnd(to) : draft.withStart(to);
    if (next == draft) return;
    _sent = next;
    widget.onChanged(next);
  }

  void _step(int ayah, {required bool end}) {
    _dragsEnd = end;
    _first = _first.clamp(ayah - _steps, ayah).clamp(1, _lastFirst).toDouble();
    _move(ayah);
  }

  int _ayahAt(double slot, double step) => (_first + slot / step).round();

  void _dragTo(double slot, double width, double step) {
    _pointer = slot;
    final edge = slot <= 0
        ? -1
        : slot >= width
        ? 1
        : 0;
    if (edge == 0) {
      _stopScroll();
    } else {
      _scroll ??= Timer.periodic(AppMotion.fade, (_) {
        final towards = _pointer <= 0 ? -1 : 1;
        setState(() => _first = (_first + towards).clamp(1, _lastFirst));
        _move(_ayahAt(_pointer.clamp(0, width), step));
      });
    }
    _move(_ayahAt(slot.clamp(0, width), step));
  }

  void _stopScroll() {
    _scroll?.cancel();
    _scroll = null;
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final draft = widget.draft;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth - _margin * 2;
        final step = width / _steps;
        double slotOf(int ayah) => (ayah - _first) * step;
        double slotAt(Offset local) =>
            (rtl ? box.maxWidth - local.dx : local.dx) - _margin;
        bool shows(int ayah) => slotOf(ayah) >= -1 && slotOf(ayah) <= width + 1;
        Widget handle(int ayah, {required bool end}) => PositionedDirectional(
          start: slotOf(ayah) + _margin - AppSpace.target / 2,
          top: 0,
          child: _Handle(
            label: end ? s.player_passageEnd : s.player_passageStart,
            ayah: ayah,
            last: _count,
            onStep: (to) => _step(to, end: end),
          ),
        );
        return Listener(
          onPointerUp: (_) => _stopScroll(),
          onPointerCancel: (_) => _stopScroll(),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTapUp: (details) {
              final ayah = _ayahAt(slotAt(details.localPosition), step);
              _dragsEnd =
                  (ayah - draft.end.ayah).abs() <
                  (ayah - draft.start.ayah).abs();
              _move(ayah);
            },
            onHorizontalDragStart: (details) {
              final slot = slotAt(details.localPosition);
              final toStart = (slot - slotOf(draft.start.ayah)).abs();
              final toEnd = (slot - slotOf(draft.end.ayah)).abs();
              _dragsEnd = toEnd < toStart || (toEnd == toStart && slot > 0);
              _changing = math.min(toStart, toEnd) <= AppSpace.target;
            },
            onHorizontalDragUpdate: (details) {
              if (_changing) {
                _dragTo(slotAt(details.localPosition), width, step);
                return;
              }
              final by = (rtl ? 1 : -1) * details.delta.dx / step;
              setState(() => _first = (_first + by).clamp(1, _lastFirst));
            },
            onHorizontalDragEnd: (_) {
              _changing = false;
              setState(() => _first = _first.roundToDouble());
            },
            child: SizedBox(
              height: 72,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _RangePainter(
                        slots: _steps + 1,
                        first: _first,
                        start: draft.start.ayah,
                        end: draft.end.ayah,
                        ink: context.furqan.ink,
                        thin: context.furqan.lineStrong,
                        rtl: rtl,
                      ),
                    ),
                  ),
                  for (
                    var ayah = _first.ceil();
                    ayah <= _first + _steps;
                    ayah++
                  )
                    PositionedDirectional(
                      start: slotOf(ayah),
                      top: 46,
                      width: _margin * 2,
                      child: ExcludeSemantics(
                        child: AppText(
                          ayah.toLocalized(context),
                          role: TextRole.tab,
                          align: TextAlign.center,
                          weight:
                              ayah >= draft.start.ayah && ayah <= draft.end.ayah
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color:
                              ayah >= draft.start.ayah && ayah <= draft.end.ayah
                              ? context.furqan.ink
                              : context.furqan.ink2,
                        ),
                      ),
                    ),
                  if (shows(draft.start.ayah))
                    handle(draft.start.ayah, end: false),
                  if (shows(draft.end.ayah)) handle(draft.end.ayah, end: true),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Handle extends StatelessWidget {
  const _Handle({
    required this.label,
    required this.ayah,
    required this.last,
    required this.onStep,
  });

  final String label;
  final int ayah;
  final int last;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    String value(int ayah) =>
        PendingS.of(context).reader_ayah(ayah.toLocalized(context));
    final up = ayah < last;
    final down = ayah > 1;
    return Semantics(
      container: true,
      slider: true,
      label: label,
      value: value(ayah),
      increasedValue: up ? value(ayah + 1) : null,
      decreasedValue: down ? value(ayah - 1) : null,
      onIncrease: up ? () => onStep(ayah + 1) : null,
      onDecrease: down ? () => onStep(ayah - 1) : null,
      child: SizedBox.square(
        dimension: AppSpace.target,
        child: Center(
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.raised,
              border: Border.all(color: c.ink, width: 8),
            ),
          ),
        ),
      ),
    );
  }
}

class _RangePainter extends CustomPainter {
  const _RangePainter({
    required this.slots,
    required this.first,
    required this.start,
    required this.end,
    required this.ink,
    required this.thin,
    required this.rtl,
  });

  final int slots;
  final double first;
  final int start;
  final int end;
  final Color ink;
  final Color thin;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width - _margin * 2;
    final step = width / (slots - 1);
    double x(num ayah) {
      final at = _margin + ((ayah - first) * step).clamp(0, width);
      return rtl ? size.width - at : at;
    }

    void bar(num from, num to, double height, Color color) => canvas.drawRect(
      Rect.fromLTRB(
        math.min(x(from), x(to)),
        _baseline - height / 2,
        math.max(x(from), x(to)),
        _baseline + height / 2,
      ),
      Paint()..color = color,
    );

    bar(first, first + slots - 1, 3, thin);
    if (end >= first && start <= first + slots - 1) bar(start, end, 9, ink);
    for (var ayah = first.ceil(); ayah <= first + slots - 1; ayah++) {
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(x(ayah), _baseline),
          width: 3,
          height: 20,
        ),
        Paint()..color = ayah >= start && ayah <= end ? ink : thin,
      );
    }
  }

  @override
  bool shouldRepaint(_RangePainter old) =>
      first != old.first ||
      start != old.start ||
      end != old.end ||
      ink != old.ink ||
      thin != old.thin ||
      rtl != old.rtl;
}
