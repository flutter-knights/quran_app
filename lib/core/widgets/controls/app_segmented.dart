import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class AppSegmented<T> extends StatelessWidget {
  const AppSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.label,
  });

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    if (!context.largeText) return _row(context);
    return LayoutBuilder(
      builder: (context, box) =>
          _fits(context, box.maxWidth) ? _row(context) : _list(),
    );
  }

  static final _style = AppType.label.copyWith(
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );

  void _pick(T value) {
    if (value != selected) onChanged?.call(value);
  }

  bool _fits(BuildContext context, double width) {
    final room = (width - 10) / options.length - 17;
    return options.every((option) {
      final painter = TextPainter(
        text: TextSpan(
          text: option.$2,
          style: DefaultTextStyle.of(context).style.merge(_style),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final fits = painter.width <= room;
      painter.dispose();
      return fits;
    });
  }

  Widget _list() => Semantics(
    label: label,
    container: label != null,
    explicitChildNodes: true,
    child: RowGroup(
      children: [
        for (final (value, text) in options)
          RadioRow(
            title: text,
            selected: value == selected,
            onTap: onChanged == null ? null : () => _pick(value),
          ),
      ],
    ),
  );

  Widget _row(BuildContext context) {
    final c = context.furqan;
    return Semantics(
      label: label,
      container: label != null,
      explicitChildNodes: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        decoration: BoxDecoration(
          color: c.sunken,
          borderRadius: BorderRadius.circular(AppRadius.r3),
          border: Border.all(color: c.line),
        ),
        child: Row(
          spacing: 2,
          children: [
            for (final (index, (value, text)) in options.indexed)
              Expanded(
                child: Semantics(
                  value: PendingS.of(context).common_position(
                    (index + 1).toLocalized(context),
                    options.length.toLocalized(context),
                  ),
                  inMutuallyExclusiveGroup: true,
                  checked: value == selected,
                  enabled: onChanged != null,
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onChanged == null ? null : () => _pick(value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: AnimatedContainer(
                        duration: context.motion.change,
                        curve: AppMotion.standard,
                        constraints: const BoxConstraints(minHeight: 44),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: value == selected
                              ? c.raised
                              : c.raised.withValues(alpha: 0),
                          borderRadius: BorderRadius.circular(AppRadius.r2),
                          border: Border.all(
                            color: value != selected
                                ? c.ink.withValues(alpha: 0)
                                : onChanged == null
                                ? c.lineStrong
                                : c.ink,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          text,
                          textAlign: TextAlign.center,
                          style: _style.copyWith(
                            color: onChanged == null
                                ? c.ink3
                                : value == selected
                                ? c.ink
                                : c.ink2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AppStepper extends StatelessWidget {
  const AppStepper({
    super.key,
    required this.value,
    required this.decrease,
    required this.increase,
    required this.decreaseLabel,
    required this.increaseLabel,
    this.semanticsValue,
  });

  final String value;
  final VoidCallback? decrease;
  final VoidCallback? increase;
  final String decreaseLabel;
  final String increaseLabel;
  final String? semanticsValue;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 2,
    children: [
      _StepButton(AppIcons.minus, decreaseLabel, decrease),
      Semantics(
        liveRegion: true,
        label: semanticsValue ?? value,
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44),
          child: AppText(
            value,
            role: TextRole.screenTitle,
            align: TextAlign.center,
          ),
        ),
      ),
      _StepButton(AppIcons.plus, increaseLabel, increase),
    ],
  );
}

class _StepButton extends StatelessWidget {
  const _StepButton(this.icon, this.label, this.onPressed);

  final AppIconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) =>
      AppIconButton(icon, label: label, onPressed: onPressed, tonal: true);
}
