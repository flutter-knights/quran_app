import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';

class AppIconButton extends StatelessWidget {
  const AppIconButton(
    this.icon, {
    super.key,
    required this.label,
    required this.onPressed,
    this.selected,
    this.tonal = false,
    this.filled = false,
    this.color,
    this.size,
  }) : _play = 0;

  const AppIconButton.play(
    this.icon, {
    super.key,
    required this.label,
    required this.onPressed,
    bool large = false,
  }) : selected = null,
       tonal = false,
       filled = true,
       color = null,
       size = null,
       _play = large ? 76 : 52;

  final AppIconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool? selected;
  final bool tonal;
  final bool filled;
  final Color? color;
  final double? size;
  final double _play;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final solid = _play > 0;
    return Semantics(
      toggled: selected,
      child: IconButton(
        tooltip: label,
        onPressed: onPressed,
        style: ButtonStyle(
          fixedSize: switch (solid ? _play : size) {
            final side? => WidgetStatePropertyAll(Size.square(side)),
            _ => null,
          },
          backgroundColor: solid
              ? WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.disabled) ? c.wash : c.solid,
                )
              : tonal
              ? WidgetStatePropertyAll(c.wash)
              : null,
          foregroundColor: solid
              ? WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.disabled) ? c.ink3 : c.onSolid,
                )
              : color == null
              ? null
              : WidgetStatePropertyAll(color),
        ),
        icon: Builder(
          builder: (context) => Opacity(
            opacity: onPressed == null && !solid ? .45 : 1,
            child: AppIcon(
              icon,
              size: _play > 52 ? 32 : 24,
              filled: filled || (selected ?? false),
            ),
          ),
        ),
      ),
    );
  }
}
