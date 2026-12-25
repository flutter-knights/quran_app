import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';

class ReaderHead extends StatelessWidget {
  const ReaderHead({
    super.key,
    required this.title,
    this.subtitle,
    required this.note,
    required this.onBack,
    required this.onIndex,
    required this.onSearch,
    this.marker,
    this.onClose,
    this.turns,
  });

  final String title;
  final String? subtitle;
  final Color note;
  final VoidCallback onBack;
  final VoidCallback onIndex;
  final VoidCallback onSearch;
  final ({String label, bool filled, VoidCallback onTap})? marker;
  final VoidCallback? onClose;
  final ({VoidCallback? previous, VoidCallback? next})? turns;

  static const _maxScale = 1.3;

  static double heightOf(BuildContext context) => math.max(
    AppSpace.target,
    MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: _maxScale).scale(44) +
        2,
  );

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final title = this.title;
    final subtitle = this.subtitle;
    return SizedBox(
      height: heightOf(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: _maxScale,
          child: Row(
            children: [
              if (turns case final turns?)
                AppIconButton(
                  AppIcons.prev,
                  key: const ValueKey('head-previous-page'),
                  label: s.foot_previousPage,
                  onPressed: turns.previous,
                  color: note,
                ),
              AppIconButton(
                AppIcons.back,
                key: const ValueKey('head-back'),
                label: s.common_back,
                onPressed: onBack,
                color: note,
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  button: true,
                  label: joined(context, [title, subtitle, s.reader_openIndex]),
                  excludeSemantics: true,
                  onTap: onIndex,
                  child: AppTap(
                    key: const ValueKey('head-title'),
                    onTap: onIndex,
                    borderRadius: BorderRadius.circular(AppRadius.r2),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            title,
                            role: TextRole.label,
                            color: note,
                            maxLines: 1,
                          ),
                          if (subtitle != null)
                            AppText(
                              subtitle,
                              role: TextRole.caption,
                              color: note,
                              maxLines: 1,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              AppIconButton(
                AppIcons.search,
                key: const ValueKey('head-search'),
                label: s.common_search,
                onPressed: onSearch,
                color: note,
              ),
              if (onClose != null)
                AppIconButton(
                  AppIcons.close,
                  key: const ValueKey('head-close'),
                  label: s.reader_clearAyah,
                  onPressed: onClose,
                  color: note,
                )
              else if (marker case final marker?)
                IconButton(
                  key: const ValueKey('head-marker'),
                  tooltip: marker.label,
                  onPressed: marker.onTap,
                  color: note,
                  icon: AppIcon(AppIcons.fasil, filled: marker.filled),
                ),
              if (turns case final turns?)
                AppIconButton(
                  AppIcons.next,
                  key: const ValueKey('head-next-page'),
                  label: s.foot_nextPage,
                  onPressed: turns.next,
                  color: note,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
