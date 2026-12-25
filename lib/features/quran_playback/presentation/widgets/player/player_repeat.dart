import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/domain/entities/repeat_pause.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/count_row.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/player_panel.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/range_ends.dart';

class PlayerRepeat extends StatelessWidget {
  const PlayerRepeat({
    super.key,
    required this.draft,
    required this.page,
    required this.onChanged,
    required this.onBack,
    this.onChooseOnPage,
  });

  final RangeDraft draft;
  final int page;
  final ValueChanged<RangeDraft> onChanged;
  final VoidCallback onBack;
  final VoidCallback? onChooseOnPage;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final endless = AppSegmented(
      label: s.player_endless,
      options: [
        (null, s.player_endlessNone),
        (RepeatTarget.eachAyah, s.player_endlessAyah),
        (RepeatTarget.range, s.player_endlessPassage),
      ],
      selected: draft.endless,
      onChanged: (target) => onChanged(draft.withEndless(target)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlayerPanelHead(
          s.player_repeatTitle,
          onBack: onBack,
          trailing: onChooseOnPage == null
              ? null
              : AppButton(
                  s.player_chooseOnPage,
                  kind: AppButtonKind.text,
                  small: true,
                  onPressed: onChooseOnPage,
                ),
        ),
        RangeEnds(draft: draft, page: page, onChanged: onChanged),
        const RowDivider(),
        CountRow(
          label: s.playback_repeatEachAyah,
          count: draft.eachAyah,
          endless: draft.endless == RepeatTarget.eachAyah,
          onChanged: (count) => onChanged(draft.copyWith(eachAyah: count)),
        ),
        const RowDivider(),
        CountRow(
          label: s.playback_repeatPassage,
          count: draft.passage,
          endless: draft.endless == RepeatTarget.range,
          onChanged: (count) => onChanged(draft.copyWith(passage: count)),
        ),
        const RowDivider(),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.gutter,
            vertical: 2,
          ),
          child: context.largeText
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppText(s.player_endless, role: TextRole.row),
                    endless,
                  ],
                )
              : Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: AppText(s.player_endless, role: TextRole.row),
                    ),
                    SizedBox(
                      width: context.isArabic ? 206 : 240,
                      child: endless,
                    ),
                  ],
                ),
        ),
        const RowDivider(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            8,
            AppSpace.gutter,
            4,
          ),
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: s.player_repeatWait,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(s.player_gapTitle, role: TextRole.row),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final pause in RepeatPause.values)
                      Semantics(
                        inMutuallyExclusiveGroup: true,
                        child: AppChip(
                          repeatPauseLabel(context, pause),
                          selected: draft.pause == pause,
                          onTap: () => onChanged(draft.copyWith(pause: pause)),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class PlayerRepeatFooter extends StatelessWidget {
  const PlayerRepeatFooter({
    super.key,
    required this.draft,
    required this.onApply,
  });

  final RangeDraft draft;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.furqan.line)),
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        10,
        AppSpace.gutter,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Semantics(
            liveRegion: true,
            child: AppText(
              totalLabel(context, draft),
              role: TextRole.caption,
              weight: FontWeight.w600,
              align: TextAlign.center,
            ),
          ),
          AppButton(
            PendingS.of(context).places_apply,
            expand: true,
            onPressed: () {
              FocusScope.of(context).unfocus();
              WidgetsBinding.instance.addPostFrameCallback((_) => onApply());
              WidgetsBinding.instance.ensureVisualUpdate();
            },
          ),
        ],
      ),
    ),
  );
}
