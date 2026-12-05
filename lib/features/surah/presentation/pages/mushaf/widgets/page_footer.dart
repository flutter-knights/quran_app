import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_paper_colors.dart';
import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

class PageFooter extends StatelessWidget {
  const PageFooter({
    super.key,
    required this.page,
    required this.hizb,
    required this.colors,
    required this.onTap,
  });

  final int page;
  final int hizb;
  final MushafPaperColors colors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: colors.background,
    child: SizedBox(
      height: pageFooterHeight,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: InkWell(
          key: const ValueKey('page-footer'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                PendingS.of(context).foot_pageHizb(
                  page.toLocalized(context),
                  hizb.toLocalized(context),
                ),
                style: TS.medium14.copyWith(color: colors.ink2),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
