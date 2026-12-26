import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class HadithDock extends StatelessWidget {
  const HadithDock({
    super.key,
    required this.child,
    this.quiet = false,
    this.root = false,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      12,
      AppSpace.gutter,
      6,
    ),
  });

  final Widget child;
  final bool quiet;
  final bool root;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.page,
        border: Border(
          top: quiet
              ? BorderSide(color: c.line)
              : BorderSide(color: c.ink, width: 2),
        ),
      ),
      child: SafeArea(
        top: false,
        bottom: !root,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSpace.contentWidth),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class DockActions extends StatelessWidget {
  const DockActions({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [for (final child in children) Expanded(child: child)],
  );
}

class DockAction extends StatelessWidget {
  const DockAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected,
    this.dimmed = false,
    this.semanticsLabel,
  });

  final AppIconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool? selected;
  final bool dimmed;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final ink = onTap == null || dimmed ? c.ink3 : c.ink;
    return Semantics(
      button: true,
      enabled: onTap != null,
      toggled: selected,
      label: semanticsLabel ?? label,
      onTap: onTap,
      excludeSemantics: true,
      child: AppTap(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.r2),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 2,
            children: [
              AppIcon(icon, color: ink, filled: selected ?? false),
              AppText(
                label,
                role: TextRole.tab,
                weight: FontWeight.w600,
                color: ink,
                align: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
