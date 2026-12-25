import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.title,
    this.subtitle,
    this.value,
    this.mark,
    this.lead,
    this.expanded,
    this.enabled = true,
    this.minHeight = 56,
    this.chevron = true,
    this.liveRegion = false,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final String? value;
  final Widget? mark;
  final Widget? lead;
  final bool? expanded;
  final bool enabled;
  final double minHeight;
  final bool chevron;
  final bool liveRegion;
  final VoidCallback? onTap;

  static final titleStyle = AppType.heading.copyWith(
    fontSize: 17,
    height: 25.5 / 17,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final large = context.largeText;
    final value = this.value == null
        ? null
        : AppText(
            this.value!,
            weight: FontWeight.w600,
            color: c.ink2,
            align: large ? TextAlign.start : TextAlign.end,
          );
    return MergeSemantics(
      child: Semantics(
        button: onTap != null,
        enabled: enabled,
        expanded: expanded,
        liveRegion: liveRegion,
        child: AppTap(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpace.gutter,
                vertical: large ? 14 : 8,
              ),
              child: Row(
                spacing: 14,
                children: [
                  ?lead,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: titleStyle.copyWith(
                            color: enabled ? c.ink : c.ink3,
                          ),
                        ),
                        if (subtitle case final subtitle?)
                          AppText(
                            subtitle,
                            role: TextRole.caption,
                            color: enabled ? c.ink2 : c.ink3,
                          ),
                        if (large) ...[?value, ?mark],
                      ],
                    ),
                  ),
                  if (!large && value != null)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width / 2,
                      ),
                      child: value,
                    ),
                  if (!large) ?mark,
                  if (expanded case final expanded?)
                    AppIcon(
                      expanded ? AppIcons.up : AppIcons.down,
                      size: 20,
                      color: c.ink2,
                    )
                  else if (chevron && onTap != null)
                    AppIcon(AppIcons.forward, size: 20, color: c.ink2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SettingSwitch extends StatelessWidget {
  const SettingSwitch({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      toggled: value,
      child: SettingRow(
        title: title,
        subtitle: subtitle,
        enabled: onChanged != null,
        chevron: false,
        onTap: onChanged == null ? null : () => onChanged!(!value),
        mark: ExcludeSemantics(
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

class RowGap extends StatelessWidget {
  const RowGap({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.furqan.sunken,
    child: const SizedBox(height: 10),
  );
}
