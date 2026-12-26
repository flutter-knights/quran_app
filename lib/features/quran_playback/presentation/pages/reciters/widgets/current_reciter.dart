import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/quran_playback/domain/entities/reciter.dart';

class CurrentReciter extends StatelessWidget {
  const CurrentReciter({
    super.key,
    required this.reciter,
    required this.surah,
    required this.downloaded,
  });

  final Reciter reciter;
  final int surah;
  final bool downloaded;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    final name = surahDisplayName(context, surah);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        8,
        AppSpace.gutter,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppText(s.reciters_current, role: TextRole.caption, color: c.ink2),
          BigName(
            reciter.person.nameIn(context.langCode),
            role: TextRole.display,
          ),
          AppText(
            joined(context, [
              if (reciter.person.recitations.length > 1)
                reciter.style.nameIn(context.langCode),
              downloaded
                  ? s.reciters_downloaded(name)
                  : s.reciters_notDownloaded(name),
            ]),
            role: TextRole.caption,
            color: c.ink2,
          ),
        ],
      ),
    );
  }
}
