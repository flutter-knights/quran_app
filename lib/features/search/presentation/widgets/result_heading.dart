import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/counted.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class CountedTitle extends StatelessWidget {
  const CountedTitle(this.title, {super.key, this.count, this.counted});

  final String title;
  final int? count;
  final Counted? counted;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return Semantics(
      header: true,
      label: joined(context, [
        title,
        if (count != null) counted?.of(context, count),
      ]),
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          text: title,
          children: [
            if (count != null)
              TextSpan(
                text: '\u2002${count.toLocalized(context)}',
                style: AppType.row.copyWith(
                  color: context.furqan.ink2,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
        style: AppType.heading.copyWith(color: context.furqan.ink),
      ),
    );
  }
}

class ResultHeading extends StatelessWidget {
  const ResultHeading(
    this.title, {
    super.key,
    this.count,
    this.counted,
    this.caption,
    this.action,
    this.onAction,
    this.actionLabel,
    this.onTap,
  });

  final String title;
  final int? count;
  final Counted? counted;
  final String? caption;
  final String? action;
  final VoidCallback? onAction;
  final String? actionLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final heading = CountedTitle(title, count: count, counted: counted);
    final end = action != null
        ? AppButton(
            action!,
            kind: AppButtonKind.text,
            small: true,
            semanticsLabel: actionLabel,
            onPressed: onAction,
          )
        : caption == null
        ? null
        : AppText(caption!, role: TextRole.caption, color: context.furqan.ink2);
    final body = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpace.gutter,
        action == null ? 14 : 5,
        action == null ? AppSpace.gutter : 8,
        action == null ? 10 : 1,
      ),
      child: end == null
          ? heading
          : context.largeText
          ? Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [heading, end],
            )
          : Row(
              spacing: 12,
              children: [
                Expanded(child: heading),
                end,
              ],
            ),
    );
    return onTap == null
        ? body
        : MergeSemantics(
            child: Semantics(
              button: true,
              child: AppTap(onTap: onTap, child: body),
            ),
          );
  }
}

class GroupRow extends StatelessWidget {
  const GroupRow(
    this.title, {
    super.key,
    this.count,
    this.counted,
    required this.detail,
    required this.onTap,
  });

  final String title;
  final int? count;
  final Counted? counted;
  final Widget detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: AppTap(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: 12,
            ),
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CountedTitle(title, count: count, counted: counted),
                      detail,
                    ],
                  ),
                ),
                AppIcon(AppIcons.forward, color: context.furqan.ink2),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
