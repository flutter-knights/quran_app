import 'package:flutter/material.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/feedback/app_skeleton.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/ahadith/domain/entities/hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_names.dart';
import 'package:quran_app/features/ahadith/presentation/utils/hadith_wording.dart';
import 'package:quran_app/features/ahadith/presentation/widgets/hadith_text.dart';

const _margin = 66.0;

class KitabHadith extends StatelessWidget {
  const KitabHadith({
    super.key,
    required this.entry,
    required this.text,
    required this.onTap,
    this.grade,
    this.divided = true,
  });

  final HadithEntry entry;
  final String? text;
  final String? grade;
  final bool divided;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final words = text?.trim() ?? '';
    final missing = PendingS.of(context).hadith_textMissing;
    final large = context.largeText;
    final body = words.isEmpty
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: AppText(missing, color: context.furqan.ink2),
          )
        : HadithText(words);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (divided)
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: large ? AppSpace.gutter : _margin,
              end: AppSpace.gutter,
            ),
            child: const RowDivider(),
          ),
        Semantics(
          button: true,
          label: [
            joined(context, [hadithLabel(context, entry.number), ?grade]),
            words.isEmpty ? missing : readable(words),
          ].join('\n'),
          onTap: onTap,
          excludeSemantics: true,
          child: AppTap(
            onTap: onTap,
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                large ? AppSpace.gutter : 6,
                14,
                AppSpace.gutter,
                14,
              ),
              child: large
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Above(entry: entry, grade: grade),
                        body,
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 58,
                          child: _Beside(entry: entry, grade: grade),
                        ),
                        const SizedBox(width: 2),
                        Expanded(child: body),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Beside extends StatelessWidget {
  const _Beside({required this.entry, required this.grade});

  final HadithEntry entry;
  final String? grade;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final (i, number) in entry.numbers.indexed)
        SizedBox(
          height: i == 0 ? hadithLine(context) : null,
          child: Center(
            heightFactor: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AppText(
                number == 0 ? '' : digits(context, number),
                role: TextRole.heading,
              ),
            ),
          ),
        ),
      if (grade case final grade?)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: AppTag(grade, outlined: true),
          ),
        ),
      AppIcon(AppIcons.forward, size: 18, color: context.furqan.ink2),
    ],
  );
}

class _Above extends StatelessWidget {
  const _Above({required this.entry, required this.grade});

  final HadithEntry entry;
  final String? grade;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      AppText(hadithLabel(context, entry.number), role: TextRole.heading),
      if (grade case final grade?) AppTag(grade, outlined: true),
      AppIcon(AppIcons.forward, size: 18, color: context.furqan.ink2),
    ],
  );
}

class KitabHadithSkeleton extends StatelessWidget {
  const KitabHadithSkeleton({super.key, this.lines = 5});

  final int lines;

  @override
  Widget build(BuildContext context) {
    final large = context.largeText;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        large ? AppSpace.gutter : 6,
        14,
        AppSpace.gutter,
        14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!large)
            SizedBox(
              width: 60,
              height: hadithLine(context),
              child: Center(
                child: AppSkeleton(
                  child: Bone(
                    width: 28,
                    height: 16,
                    borderRadius: BorderRadius.circular(AppRadius.r1),
                  ),
                ),
              ),
            ),
          Expanded(child: HadithTextSkeleton(lines: lines)),
        ],
      ),
    );
  }
}
