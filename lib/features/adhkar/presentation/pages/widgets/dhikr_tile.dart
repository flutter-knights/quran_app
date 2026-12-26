import 'package:flutter/material.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/widgets/controls/app_tap.dart';
import '../../../../../core/widgets/icons/app_icon.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../../domain/usecases/search_adhkar.dart';
import '../../utils/adhkar_labels.dart';
import 'first_words.dart';

class DhikrTile extends StatelessWidget {
  const DhikrTile({
    super.key,
    required this.hit,
    required this.onTap,
    this.showCategory = false,
    this.trailing,
  });

  final DhikrHit hit;
  final VoidCallback onTap;
  final bool showCategory;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final (:category, :dhikr) = hit;
    final times = dhikr.count > 1
        ? AppText(
            timesLabel(context, dhikr.count),
            weight: FontWeight.w600,
            color: c.ink2,
          )
        : null;
    final below = context.largeText;
    final row = MergeSemantics(
      child: Semantics(
        button: true,
        child: AppTap(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpace.gutter,
                8,
                trailing == null ? AppSpace.gutter : 4,
                6,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          dhikr.title.of(context.langCode),
                          role: TextRole.row,
                        ),
                        if (dhikr.text case final text?)
                          FirstWords(text)
                        else
                          AppText(
                            quranLabel(context, dhikr),
                            role: TextRole.caption,
                            color: c.ink2,
                          ),
                        if (showCategory)
                          AppText(
                            category.title.of(context.langCode),
                            role: TextRole.caption,
                            color: c.ink2,
                          ),
                        if (below) ?times,
                      ],
                    ),
                  ),
                  if (times != null && !below)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 14),
                      child: times,
                    ),
                  if (trailing == null)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 10),
                      child: AppIcon(AppIcons.forward, color: c.ink2),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return trailing == null
        ? row
        : Row(
            children: [
              Expanded(child: row),
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: trailing,
              ),
            ],
          );
  }
}
