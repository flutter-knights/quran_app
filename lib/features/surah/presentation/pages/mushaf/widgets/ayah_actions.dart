import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:quran_app/config/theme/color_scheme.dart';
import 'package:quran_app/config/theme/typography_styles.dart';
import 'package:quran_app/core/helper functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/ayah_share/presentation/widgets/ayah_share_sheet.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_cubit.dart';
import 'package:quran_app/features/bookmarks/presentation/cubit/saved_ayat_state.dart';
import 'package:quran_app/features/bookmarks/presentation/utils/place_notices.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/surah/presentation/utils/mushaf_paper_colors.dart';
import 'package:quran_app/generated/l10n.dart';

class AyahActions extends StatelessWidget {
  const AyahActions({
    super.key,
    required this.ayah,
    required this.colors,
    required this.onListen,
    required this.onFasil,
    this.onTafsir,
  });

  final AyahIdentifier ayah;
  final MushafPaperColors colors;
  final VoidCallback onListen;
  final VoidCallback onFasil;
  final VoidCallback? onTafsir;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final scheme = context.colorScheme;
    final tafsir = onTafsir;
    final actions = [
      _Action(
        key: const ValueKey('leaf-listen'),
        icon: HugeIcons.strokeRoundedPlay,
        label: s.leaf_listenFromHere,
        color: scheme.onPrimary,
        fill: scheme.primary,
        onTap: onListen,
      ),
      if (tafsir != null)
        _Action(
          key: const ValueKey('leaf-tafsir'),
          icon: HugeIcons.strokeRoundedBookOpen01,
          label: s.leaf_tafsir,
          color: colors.ink,
          onTap: tafsir,
        ),
      _Action(
        key: const ValueKey('leaf-fasil'),
        icon: HugeIcons.strokeRoundedBookmark03,
        label: s.leaf_fasil,
        color: colors.ink,
        onTap: onFasil,
      ),
      BlocSelector<SavedAyatCubit, SavedAyatState, bool>(
        selector: (state) => state.contains(ayah),
        builder: (context, saved) => _Action(
          key: const ValueKey('leaf-save'),
          icon: saved
              ? HugeIcons.strokeRoundedBookmarkCheck02
              : HugeIcons.strokeRoundedBookmark02,
          label: s.leaf_saveAyah,
          color: colors.ink,
          toggled: saved,
          onTap: () => _toggleSave(context),
        ),
      ),
      if (tafsir == null)
        _Action(
          key: const ValueKey('leaf-share'),
          icon: HugeIcons.strokeRoundedShare08,
          label: S.of(context).share,
          color: colors.ink,
          onTap: () => AyahShareSheet.show(context, ayah: ayah),
        ),
    ];
    return IntrinsicHeight(
      child: Row(
        children: [
          for (final (i, action) in actions.indexed) ...[
            if (i > 0) VerticalDivider(width: 1, color: colors.accent),
            Expanded(child: action),
          ],
        ],
      ),
    );
  }

  Future<void> _toggleSave(BuildContext context) async {
    final saved = context.read<SavedAyatCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final s = PendingS.current;
    final ayahText = ayah.ayah.toLocalized(context);
    final surahText = surahDisplayName(context, ayah.surah);
    final existing = saved.state.find(ayah);
    if (existing != null) {
      await saved.remove(existing);
      if (saved.state.contains(ayah)) return showPlaceWriteError(messenger);
      showPlaceNotice(
        messenger,
        s.savedAyat_removed(ayahText, surahText),
        onUndo: () => saved.restore(existing),
      );
      return;
    }
    final place = await saved.save(ayah);
    if (place == null) {
      if (saved.state.error != null) showPlaceWriteError(messenger);
      return;
    }
    showPlaceNotice(
      messenger,
      s.savedAyat_saved(ayahText, surahText),
      onUndo: () => saved.remove(place),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.fill,
    this.toggled,
  });

  final List<List<dynamic>> icon;
  final String label;
  final Color color;
  final Color? fill;
  final bool? toggled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: toggled,
      container: true,
      child: Material(
        color: fill ?? Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 4,
                children: [
                  HugeIcon(icon: icon, color: color, size: 22),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TS.semi14.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
