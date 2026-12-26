import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_tap.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';

class PersonRow extends StatelessWidget {
  const PersonRow({
    super.key,
    required this.person,
    required this.current,
    required this.surah,
    required this.downloaded,
    required this.onChoose,
  });

  final ReciterPerson person;
  final Reciter current;
  final int surah;
  final List<Reciter> downloaded;
  final ValueChanged<Reciter> onChoose;

  @override
  Widget build(BuildContext context) {
    final recitations = person.recitations;
    final name = person.nameIn(context.langCode);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        AppText(name, role: TextRole.row),
        if (downloaded.isNotEmpty) _Downloaded(surah, _styles(context)),
      ],
    );
    if (recitations.length == 1) {
      final reciter = recitations.single;
      return MergeSemantics(
        child: Semantics(
          inMutuallyExclusiveGroup: true,
          checked: reciter == current,
          child: AppTap(
            onTap: () => onChoose(reciter),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.gutter,
                  vertical: 8,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(child: words),
                    RadioMark(selected: reciter == current),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: 10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          words,
          Wrap(
            spacing: 10,
            children: [
              for (final reciter in recitations)
                Semantics(
                  inMutuallyExclusiveGroup: true,
                  child: AppChip(
                    reciter.style.nameIn(context.langCode),
                    semanticsLabel: joined(context, [
                      name,
                      reciter.style.nameIn(context.langCode),
                    ]),
                    selected: reciter == current,
                    onTap: () => onChoose(reciter),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  String? _styles(BuildContext context) => person.recitations.length == 1
      ? null
      : joined(context, [
          for (final reciter in downloaded)
            reciter.style.nameIn(context.langCode),
        ]);
}

class _Downloaded extends StatelessWidget {
  const _Downloaded(this.surah, this.styles);

  final int surah;
  final String? styles;

  @override
  Widget build(BuildContext context) {
    final c = context.furqan;
    return Row(
      spacing: 6,
      children: [
        AppIcon(AppIcons.done, size: 18, color: c.ink2),
        Expanded(
          child: AppText(
            joined(context, [
              PendingS.of(
                context,
              ).reciters_downloaded(surahDisplayName(context, surah)),
              styles,
            ]),
            role: TextRole.caption,
            color: c.ink2,
          ),
        ),
      ],
    );
  }
}
