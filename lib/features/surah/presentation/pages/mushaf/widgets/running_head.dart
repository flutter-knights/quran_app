import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/design/directional_icons.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_paper_colors.dart';
import 'package:skeletonizer/skeletonizer.dart';

class RunningHead extends StatelessWidget {
  const RunningHead({
    super.key,
    required this.surahName,
    required this.juz,
    required this.colors,
    required this.onBack,
    required this.onOpenMenu,
    required this.onSearch,
    required this.onSavePage,
    this.placesColor,
  });

  final String surahName;
  final int juz;
  final MushafPaperColors colors;
  final VoidCallback onBack;
  final VoidCallback onOpenMenu;
  final VoidCallback onSearch;
  final VoidCallback onSavePage;
  final Color? placesColor;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final localizations = MaterialLocalizations.of(context);
    final hairline = BorderSide(color: colors.accent);
    Widget button(
      String key,
      String tooltip,
      List<List<dynamic>> icon,
      VoidCallback onPressed, {
      Color? color,
    }) => IconButton(
      key: ValueKey(key),
      tooltip: tooltip,
      onPressed: onPressed,
      icon: HugeIcon(icon: icon, color: color ?? colors.ink),
    );
    return Material(
      color: colors.background,
      child: SizedBox(
        height: 48,
        child: Stack(
          children: [
            Positioned.fill(
              child: Row(
                children: [
                  button(
                    'head-back',
                    localizations.backButtonTooltip,
                    backArrowIcon(context),
                    onBack,
                  ),
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: _Chip(
                        key: const ValueKey('head-surah'),
                        colors: colors,
                        onTap: onOpenMenu,
                        label: surahName.isEmpty ? null : surahName,
                      ),
                    ),
                  ),
                  button(
                    'head-search',
                    localizations.searchFieldLabel,
                    HugeIcons.strokeRoundedSearch01,
                    onSearch,
                  ),
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: _Chip(
                        key: const ValueKey('head-juz'),
                        colors: colors,
                        onTap: onOpenMenu,
                        label: s.head_juz(juz.toLocalized(context)),
                      ),
                    ),
                  ),
                  button(
                    'head-places',
                    s.fasil_savePage,
                    HugeIcons.strokeRoundedBookmark02,
                    onSavePage,
                    color: placesColor,
                  ),
                ],
              ),
            ),
            PositionedDirectional(
              start: 0,
              end: 0,
              bottom: 0,
              height: 4,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: hairline, bottom: hairline),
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

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.colors,
    required this.onTap,
    required this.label,
  });

  final MushafPaperColors colors;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final label = this.label;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Center(
          widthFactor: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                Flexible(
                  child: label == null
                      ? Skeletonizer(
                          key: const ValueKey('head-surah-loading'),
                          effect: SolidColorEffect(
                            color: colors.ink.withValues(alpha: 0.12),
                          ),
                          child: Bone(
                            width: 48,
                            height: 14,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        )
                      : Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TS.bold14.copyWith(color: colors.ink),
                        ),
                ),
                HugeIcon(
                  icon: HugeIcons.strokeRoundedArrowDown01,
                  size: 14,
                  color: colors.ink2,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
