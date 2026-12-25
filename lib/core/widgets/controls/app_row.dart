import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class AppRow extends StatelessWidget {
  const AppRow({
    super.key,
    required this.title,
    this.subtitle,
    this.number,
    this.icon,
    this.lead,
    this.value,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.chevron = false,
    this.selected = false,
    this.kufic = false,
    this.enabled = true,
    this.color,
    this.semanticsLabel,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSpace.gutter,
      vertical: 12,
    ),
  });

  final String title;
  final String? subtitle;
  final String? number;
  final AppIconData? icon;
  final Widget? lead;
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool chevron;
  final bool selected;
  final bool kufic;
  final bool enabled;
  final Color? color;
  final String? semanticsLabel;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final ink = enabled ? color ?? c.ink : c.ink3;
    final below = context.largeText && value != null;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(
          title,
          role: kufic ? TextRole.heading : TextRole.row,
          color: ink,
        ),
        if (subtitle case final subtitle?)
          AppText(subtitle, role: TextRole.caption, color: c.ink2),
        if (below) AppText(value!, weight: FontWeight.w600, color: c.ink2),
      ],
    );
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: trailing == null
            ? padding
            : padding.copyWith(top: 8, bottom: 8),
        child: Row(
          children: [
            if (number case final number?)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 30),
                  child: AppText(
                    number,
                    role: TextRole.row,
                    color: c.ink2,
                    align: TextAlign.center,
                  ),
                ),
              ),
            if (icon case final icon?)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 14),
                child: AppIcon(icon, color: ink),
              ),
            if (lead case final lead?)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 14),
                child: lead,
              ),
            Expanded(child: text),
            if (value != null && !below)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 14),
                child: AppText(value!, weight: FontWeight.w600, color: c.ink2),
              ),
            if (trailing case final trailing?)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: trailing,
              ),
            if (chevron)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 10),
                child: AppIcon(AppIcons.forward, color: c.ink2),
              ),
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        enabled: enabled,
        selected: selected ? true : null,
        label: semanticsLabel,
        excludeSemantics: semanticsLabel != null && trailing == null,
        onTap: semanticsLabel != null && enabled ? onTap : null,
        child: AppTap(
          color: selected ? c.sunken : Colors.transparent,
          onTap: enabled ? onTap : null,
          onLongPress: enabled ? onLongPress : null,
          child: row,
        ),
      ),
    ).splitWhen(trailing != null && onTap != null, this);
  }
}

extension on Widget {
  Widget splitWhen(bool split, AppRow row) => split
      ? Semantics(
          container: true,
          explicitChildNodes: true,
          child: (this as MergeSemantics).child,
        )
      : this;
}

class RowDivider extends StatelessWidget {
  const RowDivider({super.key, this.inset = 0});

  final double inset;

  @override
  Widget build(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    indent: inset,
    endIndent: inset,
    color: context.furqan.line,
  );
}

class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (i, child) in children.indexed) ...[
        if (i > 0) const RowDivider(),
        child,
      ],
    ],
  );
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.live = false,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final AppIconData? icon;
  final bool live;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      liveRegion: live,
      child: AppRow(
        title: title,
        subtitle: subtitle,
        icon: icon,
        enabled: onChanged != null,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        trailing: ExcludeSemantics(
          child: IgnorePointer(
            child: ExcludeFocus(
              child: Switch(
                value: value,
                onChanged: onChanged == null ? null : (_) {},
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class RadioMark extends StatelessWidget {
  const RadioMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return AnimatedContainer(
      duration: context.motion.change,
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? c.solid : c.lineStrong,
          width: selected ? 7.5 : 2,
        ),
      ),
    );
  }
}

class RadioRow extends StatelessWidget {
  const RadioRow({
    super.key,
    required this.title,
    this.subtitle,
    this.lead,
    this.trailing,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? lead;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: AppRow(
      title: title,
      subtitle: subtitle,
      enabled: onTap != null,
      onTap: onTap,
      trailing: trailing,
      lead: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 14,
        children: [
          RadioMark(selected: selected),
          ?lead,
        ],
      ),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(
    this.title, {
    super.key,
    this.actionLabel,
    this.onAction,
    this.top = 26,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(
      AppSpace.gutter,
      onAction == null ? top : top - 10,
      onAction == null ? AppSpace.gutter : 8,
      onAction == null ? 8 : 0,
    ),
    child: Row(
      children: [
        Expanded(child: AppText(title, role: TextRole.heading, heading: true)),
        if (onAction != null && actionLabel != null)
          TextButton(
            onPressed: onAction,
            child: Text(
              actionLabel!,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    ),
  );
}
