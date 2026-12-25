import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/theme/app_palette.dart';
import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/palette_context.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../domain/entities/dhikr.dart';
import '../../utils/adhkar_labels.dart';
import '../../utils/settle_gate.dart';
import 'strand_painter.dart';

class CountingZone extends StatefulWidget {
  const CountingZone({
    super.key,
    required this.dhikr,
    required this.count,
    required this.gate,
    required this.onTap,
  });

  final Dhikr dhikr;
  final int count;
  final SettleGate gate;
  final VoidCallback onTap;

  @override
  State<CountingZone> createState() => _CountingZoneState();
}

class _CountingZoneState extends State<CountingZone> {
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

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final scheme = context.colorScheme;
    final ink = context.palette.primaryInk;
    final CountingZone(:dhikr, :count, :gate) = widget;
    final complete = count == dhikr.count;
    final value = dhikr.count == 1
        ? s.adhkar_times_1
        : positionLabel(context, count, dhikr.count);
    final hint = !complete
        ? dhikr.count == 1
              ? s.adhkar_tapAfterReading
              : s.adhkar_tapToCount
        : gate.accepting
        ? s.adhkar_tapToMoveOn
        : '';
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
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            border: Border(top: BorderSide(color: scheme.secondary)),
          ),
          child: Padding(
            padding: EdgeInsets.only(
              top: 10,
              bottom: 10 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              children: [
                Expanded(
                  flex: 5,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: complete
                        ? Row(
                            spacing: 6,
                            children: [
                              HugeIcon(
                                icon: HugeIcons.strokeRoundedTick02,
                                color: ink,
                                size: 24,
                              ),
                              Text(
                                s.adhkar_complete,
                                style: TS.bold32.copyWith(
                                  color: ink,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            count == 0
                                ? timesInWords(context, dhikr.count)
                                : value,
                            style: TS.bold32.copyWith(
                              color: scheme.onSurface,
                              height: 1.2,
                            ),
                          ),
                  ),
                ),
                Expanded(
                  flex: 9,
                  child: TweenAnimationBuilder(
                    key: ValueKey(dhikr.id),
                    tween: Tween(end: count.toDouble()),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    builder: (context, counted, _) => RepaintBoundary(
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: StrandPainter(
                          counted: counted,
                          total: dhikr.count,
                          line: scheme.secondary,
                          ink: ink,
                          fill: scheme.surfaceContainer,
                          towardsStart:
                              Directionality.of(context) == TextDirection.rtl
                              ? 1
                              : -1,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      hint,
                      style: TS.medium14.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
