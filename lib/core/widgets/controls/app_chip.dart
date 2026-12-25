import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';

class AppChip extends StatelessWidget {
  const AppChip(
    this.label, {
    super.key,
    required this.selected,
    required this.onTap,
    this.icon,
    this.trailingIcon,
    this.enabled = true,
    this.semanticsLabel,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final AppIconData? icon;
  final AppIconData? trailingIcon;
  final bool enabled;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final text = selected ? c.onSolid : c.ink;
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : .45,
        child: InkWell(
          onTap: enabled ? onTap : null,
          customBorder: const StadiumBorder(),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: context.motion.change,
                constraints: const BoxConstraints(minHeight: 40),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: ShapeDecoration(
                  color: selected ? c.solid : Colors.transparent,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: selected ? c.solid : c.lineStrong,
                      width: 1.5,
                    ),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    if (icon case final icon?)
                      AppIcon(icon, size: 18, color: text),
                    Flexible(
                      child: Text(
                        label,
                        semanticsLabel: semanticsLabel,
                        style: AppType.label.copyWith(
                          fontSize: 15,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: text,
                        ),
                      ),
                    ),
                    if (trailingIcon case final icon?)
                      AppIcon(icon, size: 18, color: text),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppTag extends StatelessWidget {
  const AppTag(this.label, {super.key, this.outlined = false});

  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Container(
      constraints: const BoxConstraints(minHeight: 26),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: outlined ? null : c.wash,
        borderRadius: BorderRadius.circular(AppRadius.r1),
        border: outlined ? Border.all(color: c.lineStrong) : null,
      ),
      child: Text(
        label,
        style: AppType.caption.copyWith(
          color: c.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
