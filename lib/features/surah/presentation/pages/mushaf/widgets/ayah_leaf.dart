import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/helper functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/design/app_status_badge.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/ayah_actions.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_paper_colors.dart';
import 'package:quran_app/features/surah/presentation/utils/surah_caption.dart';
import 'package:quran_app/features/tafsir/presentation/widgets/tafsir_section.dart';
import 'package:quran_app/generated/l10n.dart';

class AyahLeaf extends StatelessWidget {
  const AyahLeaf({
    super.key,
    required this.ayah,
    required this.colors,
    required this.onClose,
    required this.onListenFromHere,
    required this.onListenFromSurahStart,
    required this.onListenPage,
    required this.onFasil,
    required this.onExpand,
    required this.tafsirLead,
  });

  final AyahIdentifier ayah;
  final MushafPaperColors colors;
  final VoidCallback onClose;
  final VoidCallback onListenFromHere;
  final VoidCallback onListenFromSurahStart;
  final VoidCallback onListenPage;
  final VoidCallback onFasil;
  final VoidCallback onExpand;
  final bool tafsirLead;

  bool get _isBanner => ayah.ayah == 0;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final strings = S.of(context);
    final name = surahDisplayName(context, ayah.surah);
    final title = _isBanner
        ? s.mushaf_surahTitle(name)
        : s.playback_mediaTitle(name, ayah.ayah.toLocalized(context));
    return GestureDetector(
      onVerticalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity > 300) onClose();
        if (!_isBanner && velocity < -300) onExpand();
      },
      child: Material(
        color: colors.leaf,
        shape: Border(top: BorderSide(color: colors.accent)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TS.bold16.copyWith(color: colors.ink),
                        ),
                        if (_isBanner)
                          Text(
                            surahCaption(context, ayah.surah),
                            style: TS.medium14.copyWith(color: colors.ink2),
                          ),
                      ],
                    ),
                  ),
                  if (quran.isSajdahVerse(ayah.surah, ayah.ayah))
                    AppStatusBadge(
                      color: colors.accent,
                      label: s.leaf_sajda,
                      showDot: false,
                    ),
                  TextButton.icon(
                    key: const ValueKey('leaf-close'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: colors.ink,
                    ),
                    onPressed: onClose,
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedCancel01,
                      size: 18,
                    ),
                    label: Text(strings.playback_close, style: TS.semi14),
                  ),
                ],
              ),
              if (_isBanner)
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: FilledButton(
                        key: const ValueKey('leaf-surah-start'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                        ),
                        onPressed: onListenFromSurahStart,
                        child: Text(
                          s.mushaf_playFromSurahStart,
                          textAlign: TextAlign.center,
                          style: TS.semi14,
                        ),
                      ),
                    ),
                    Expanded(
                      child: OutlinedButton(
                        key: const ValueKey('leaf-page'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          foregroundColor: colors.ink,
                          side: BorderSide(color: colors.accent),
                        ),
                        onPressed: onListenPage,
                        child: Text(
                          s.mushaf_playWholePage,
                          textAlign: TextAlign.center,
                          style: TS.semi14,
                        ),
                      ),
                    ),
                  ],
                )
              else ...[
                AyahActions(
                  ayah: ayah,
                  colors: colors,
                  onListen: onListenFromHere,
                  onFasil: onFasil,
                  onTafsir: onExpand,
                ),
                if (tafsirLead)
                  TafsirSection(
                    key: const ValueKey('tafsir-lead'),
                    ayah: ayah,
                    ink: colors.ink,
                    mutedInk: colors.ink2,
                    buttonStyle: colors.paperButton(),
                    lead: true,
                    onTap: onExpand,
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
