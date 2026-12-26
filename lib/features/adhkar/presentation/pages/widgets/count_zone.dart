import 'package:flutter/material.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/icons/app_icon.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../../domain/entities/dhikr.dart';
import '../../utils/adhkar_labels.dart';
import '../../utils/settle_gate.dart';
import 'count_marks.dart';

class CountZone extends StatefulWidget {
  const CountZone({
    super.key,
    required this.dhikr,
    required this.count,
    required this.gate,
    required this.onTap,
    this.next,
    this.side = false,
    this.inset = EdgeInsets.zero,
  });

  static const barHeight = 92.0;
  static const share = .45;

  final Dhikr dhikr;
  final int count;
  final SettleGate gate;
  final VoidCallback onTap;
  final Dhikr? next;
  final bool side;
  final EdgeInsets inset;

  @override
  State<CountZone> createState() => _CountZoneState();
}

class _CountZoneState extends State<CountZone> {
  static const _slop = 40.0;

  final _presses = <int, ({Object? token, Offset at})>{};

  void _down(PointerDownEvent event) {
    _presses[event.pointer] = (token: widget.gate.press(), at: event.position);
    widget.gate.touched();
  }

  void _up(PointerUpEvent event) {
    final press = _presses.remove(event.pointer);
    if (press == null || (event.position - press.at).distance > _slop) return;
    if (widget.gate.release(press.token)) widget.onTap();
  }

  void _activate() {
    if (widget.gate.accepting) widget.onTap();
  }

  String _hint(BuildContext context, {required bool complete}) {
    final s = PendingS.of(context);
    if (!complete) {
      return widget.dhikr.count == 1
          ? s.adhkar_tapAfterReading
          : s.adhkar_tapToCount;
    }
    if (widget.gate.accepting) return s.adhkar_tapToMoveOn;
    return switch (widget.next) {
      final next? => s.adhkar_next(
        next.title.of(context.langCode),
        timesLabel(context, next.count),
      ),
      null => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final CountZone(:dhikr, :count, :side, :inset) = widget;
    final complete = count == dhikr.count;
    final once = dhikr.count == 1;
    final hint = _hint(context, complete: complete);
    final value = once
        ? s.adhkar_times_1
        : positionLabel(context, count, dhikr.count);
    final edge = BorderSide(color: c.ink, width: 2);
    return Semantics(
      container: true,
      button: true,
      label: dhikr.title.of(context.langCode),
      value: complete ? s.adhkar_complete : value,
      increasedValue: complete
          ? null
          : positionLabel(context, count + 1, dhikr.count),
      hint: hint,
      onTap: _activate,
      onIncrease: complete ? null : _activate,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: _up,
        onPointerCancel: (event) => _presses.remove(event.pointer),
        child: AnimatedContainer(
          duration: context.motion.press,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: complete ? c.met : c.sunken,
            border: side
                ? BorderDirectional(start: edge)
                : BorderDirectional(top: edge),
          ),
          padding:
              EdgeInsets.symmetric(
                horizontal: once && !side ? AppSpace.gutter : 24,
              ) +
              inset,
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.3,
            child: LayoutBuilder(
              builder: (context, box) => FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: box.maxWidth.clamp(0, 480),
                  child: once
                      ? _Once(complete: complete, side: side, hint: hint)
                      : _Many(dhikr: dhikr, count: count, hint: hint),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Many extends StatelessWidget {
  const _Many({required this.dhikr, required this.count, required this.hint});

  final Dhikr dhikr;
  final int count;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final complete = count == dhikr.count;
    final ink = complete ? c.onMet : c.ink;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 22,
      children: [
        SizedBox(
          height: TextRole.count.style.fontSize,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: count == 0
                ? AppText(
                    timesInWords(context, dhikr.count),
                    role: TextRole.display,
                    color: ink,
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    spacing: 12,
                    children: [
                      AppText(
                        count.toLocalized(context),
                        role: TextRole.count,
                        color: ink,
                      ),
                      AppText(
                        complete
                            ? s.adhkar_complete
                            : s.adhkar_of(dhikr.count.toLocalized(context)),
                        role: TextRole.title,
                        color: ink,
                      ),
                    ],
                  ),
          ),
        ),
        CountMarks(total: dhikr.count, count: count),
        AppText(
          hint,
          role: complete ? TextRole.row : TextRole.caption,
          color: complete ? c.onMet : c.ink2,
          align: TextAlign.center,
        ),
      ],
    );
  }
}

class _Once extends StatelessWidget {
  const _Once({required this.complete, required this.side, required this.hint});

  final bool complete;
  final bool side;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final ring = AnimatedContainer(
      duration: context.motion.press,
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: complete ? c.onMet : c.onMet.withValues(alpha: 0),
        border: Border.all(
          color: complete ? c.onMet : c.lineStrong,
          width: 2.5,
        ),
      ),
      child: complete ? AppIcon(AppIcons.check, color: c.met) : null,
    );
    final words = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: side
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        AppText(
          complete ? s.adhkar_complete : s.adhkar_times_1,
          role: TextRole.title,
          color: complete ? c.onMet : c.ink,
        ),
        if (hint.isNotEmpty)
          AppText(
            hint,
            role: TextRole.caption,
            color: complete ? c.onMet : c.ink2,
            align: side ? TextAlign.center : null,
          ),
      ],
    );
    return side
        ? Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 22,
            children: [ring, words],
          )
        : Row(
            spacing: 16,
            children: [
              ring,
              Expanded(child: words),
            ],
          );
  }
}
