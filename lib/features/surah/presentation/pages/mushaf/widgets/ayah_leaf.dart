import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/helper functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/design/app_status_badge.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/ayah_actions.dart';
import 'package:quran_app/features/surah/presentation/pages/mushaf/widgets/leaf_sheet.dart';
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
    this.page,
    this.juz,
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
  final int? page;
  final int? juz;

  bool get _isBanner => ayah.ayah == 0;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final strings = S.of(context);
    final name = surahDisplayName(context, ayah.surah);
    final title = _isBanner
        ? s.mushaf_surahTitle(name)
        : s.playback_mediaTitle(name, ayah.ayah.toLocalized(context));
    final caption = _isBanner
        ? surahCaption(context, ayah.surah)
        : page != null && juz != null
        ? s.leaf_pageJuz(page!.toLocalized(context), juz!.toLocalized(context))
        : null;
    return GestureDetector(
      onVerticalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity > 300) onClose();
        if (!_isBanner && velocity < -300) onExpand();
      },
      child: LeafSheet(
        colors: colors,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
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
                        if (caption != null)
                          Text(
                            caption,
                            style: TS.semi12.copyWith(color: colors.ink2),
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
                  IconButton(
                    key: const ValueKey('leaf-close'),
                    tooltip: strings.playback_close,
                    style: colors.paperButton(),
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    onPressed: onClose,
                    icon: HugeIcon(
                      icon: HugeIcons.strokeRoundedCancel01,
                      color: colors.ink,
                      size: 20,
                    ),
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
                        style: colors
                            .paperButton(outlined: true)
                            .copyWith(
                              minimumSize: const WidgetStatePropertyAll(
                                Size(0, 48),
                              ),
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
                    surface: colors.background,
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
