import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';

enum NoticeTone { neutral, warning, error, working }

class Notice extends StatelessWidget {
  const Notice({
    super.key,
    required this.title,
    this.message,
    this.tone = NoticeTone.neutral,
    this.icon,
    this.action,
    this.onClose,
    this.live = false,
  });

  final String title;
  final String? message;
  final NoticeTone tone;
  final AppIconData? icon;
  final Widget? action;
  final VoidCallback? onClose;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final (fill, tint, fallback) = switch (tone) {
      NoticeTone.neutral => (c.sunken, c.ink, AppIcons.info),
      NoticeTone.warning => (c.warnSoft, c.warn, AppIcons.warn),
      NoticeTone.error => (c.badSoft, c.bad, AppIcons.error),
      NoticeTone.working => (c.okSoft, c.ok, AppIcons.done),
    };
    return Semantics(
      container: true,
      liveRegion:
          live || tone == NoticeTone.error || tone == NoticeTone.warning,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadius.r3),
          border: tone == NoticeTone.neutral ? Border.all(color: c.line) : null,
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            14,
            12,
            onClose == null ? 14 : 2,
            action == null ? 12 : 4,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(icon ?? fallback, color: tint),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppType.caption.copyWith(
                        color: c.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (message case final message?)
                      Text(
                        message,
                        style: AppType.caption.copyWith(
                          color: c.ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ?action,
                  ],
                ),
              ),
              if (onClose != null)
                Transform.translate(
                  offset: const Offset(0, -12),
                  child: AppIconButton(
                    AppIcons.close,
                    label: PendingS.of(context).common_close,
                    onPressed: onClose,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
