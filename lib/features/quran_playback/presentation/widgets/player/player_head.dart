import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/core/widgets/type/big_name.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_cubit.dart';
import 'package:quran_app/features/quran_playback/presentation/cubit/playback/playback_state.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/trimmed_box.dart';

class PlayerTopRow extends StatelessWidget {
  const PlayerTopRow({
    super.key,
    required this.state,
    required this.transportHidden,
    this.title,
  });

  final PlaybackState state;
  final bool transportHidden;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final cubit = context.read<PlaybackCubit>();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpace.target),
        child: Row(
          children: [
            AppIconButton(
              AppIcons.down,
              label: s.player_minimize,
              onPressed: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: title == null
                  ? const SizedBox.shrink()
                  : BigName(title!, role: TextRole.title),
            ),
            if (state.isActive && transportHidden)
              state.canPause
                  ? AppIconButton(
                      AppIcons.pause,
                      label: s.reader_pause,
                      tonal: true,
                      onPressed: cubit.pause,
                    )
                  : AppIconButton(
                      AppIcons.play,
                      label: s.player_continue,
                      tonal: true,
                      onPressed: cubit.resume,
                    )
            else if (state.isActive)
              AppButton(
                s.mushaf_endRecitation,
                kind: AppButtonKind.text,
                small: true,
                onPressed: cubit.stop,
              ),
          ],
        ),
      ),
    );
  }
}

class PlayerName extends StatelessWidget {
  const PlayerName({
    super.key,
    required this.state,
    required this.ayah,
    required this.range,
    required this.onOpenPage,
    this.showsName = true,
  });

  final PlaybackState state;
  final AyahIdentifier ayah;
  final RangeDraft range;
  final VoidCallback? onOpenPage;
  final bool showsName;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    const role = TextRole.name;
    final height =
        MediaQuery.textScalerOf(
          context,
        ).clamp(maxScaleFactor: role.maxScale).scale(role.style.fontSize!) *
        role.style.height!;
    final page = quran
        .getPageNumber(ayah.surah, ayah.realAyah)
        .toLocalized(context);
    final place = AppText(
      state.isActive
          ? s.reader_ayahOf(
              ayah.realAyah.toLocalized(context),
              RangeDraft.lastAyahOf(ayah.surah).ayah.toLocalized(context),
            )
          : rangeLabel(context, range.start, range.end),
      role: TextRole.row,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showsName)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
            child: TrimmedBox(
              height: height,
              bottom: playerSubRowTrim,
              child: BigName(surahDisplayName(context, ayah.surah)),
            ),
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: AppSpace.gutter,
            end: 8,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpace.target),
            child: Row(
              children: [
                Expanded(child: place),
                if (onOpenPage case final onOpenPage?)
                  Semantics(
                    container: true,
                    child: AppButton(
                      s.places_page(page),
                      semanticsLabel: s.player_openPage(page),
                      kind: AppButtonKind.text,
                      small: true,
                      onPressed: onOpenPage,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
