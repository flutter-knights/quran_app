import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/paper_colors.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/constants/mushaf_paper.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/surah/presentation/utils/enum_localization.dart';

const sharePapers = [
  MushafPaper.cream,
  MushafPaper.gray,
  MushafPaper.sepia,
  MushafPaper.green,
  MushafPaper.night,
  MushafPaper.slateNight,
];

class PaperSwatches extends StatelessWidget {
  const PaperSwatches({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final MushafPaper selected;
  final ValueChanged<MushafPaper> onSelected;

  @override
  Widget build(BuildContext context) {
    final label = PendingS.of(context).share_paper;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 2,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              12,
              AppSpace.gutter,
              0,
            ),
            child: ExcludeSemantics(
              child: AppText(
                label,
                role: TextRole.label,
                weight: FontWeight.w600,
              ),
            ),
          ),
          if (context.largeText)
            RowGroup(
              children: [
                for (final paper in sharePapers)
                  RadioRow(
                    key: ValueKey('share-paper-${paper.name}'),
                    title: paper.localized(context),
                    lead: _Disc(paper: paper, selected: false),
                    selected: paper == selected,
                    onTap: () => onSelected(paper),
                  ),
              ],
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final paper in sharePapers)
                    Expanded(
                      child: _Swatch(
                        key: ValueKey('share-paper-${paper.name}'),
                        paper: paper,
                        selected: paper == selected,
                        onTap: () => onSelected(paper),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.paper,
    required this.selected,
    required this.onTap,
  });

  final MushafPaper paper;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    final name = paper.localized(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: name,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              spacing: 5,
              children: [
                _Disc(paper: paper, selected: selected),
                AppText(
                  name,
                  role: TextRole.tab,
                  weight: selected ? FontWeight.w700 : null,
                  color: selected ? c.ink : c.ink2,
                  align: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Disc extends StatelessWidget {
  const _Disc({required this.paper, required this.selected});

  final MushafPaper paper;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: paper.colors.background,
        border: selected ? null : Border.all(color: c.lineStrong, width: 1.5),
        boxShadow: selected
            ? [
                BoxShadow(color: c.ink, spreadRadius: 5),
                BoxShadow(color: c.raised, spreadRadius: 2),
              ]
            : null,
      ),
    );
  }
}
