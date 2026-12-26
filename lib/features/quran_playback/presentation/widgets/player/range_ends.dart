import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/entities/ayah_identifier.dart';
import 'package:quran_app/features/quran_playback/domain/entities/range_draft.dart';
import 'package:quran_app/features/quran_playback/presentation/utils/playback_labels.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/crossing_line.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/number_field.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/range_line.dart';

class RangeEnds extends StatelessWidget {
  const RangeEnds({
    super.key,
    required this.draft,
    required this.page,
    required this.onChanged,
  });

  final RangeDraft draft;
  final int page;
  final ValueChanged<RangeDraft> onChanged;

  @override
  Widget build(BuildContext context) => draft.crossesSurahs
      ? _Crossing(draft: draft, onChanged: onChanged)
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Ends(draft: draft, page: page, onChanged: onChanged),
            RangeLine(draft: draft, onChanged: onChanged),
          ],
        );
}

class _Ends extends StatelessWidget {
  const _Ends({
    required this.draft,
    required this.page,
    required this.onChanged,
  });

  final RangeDraft draft;
  final int page;
  final ValueChanged<RangeDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    Widget end(
      String word,
      String label,
      int ayah,
      ValueChanged<int> onTyped,
    ) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        ExcludeSemantics(child: AppText(word, role: TextRole.row)),
        NumberField(
          value: ayah,
          label: s.player_type(label, ayah.toLocalized(context)),
          onChanged: onTyped,
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpace.gutter,
        end: 8,
        top: 4,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 4,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              end(
                s.player_fromShort,
                s.player_from,
                draft.start.ayah,
                (ayah) => onChanged(draft.withStart(ayah)),
              ),
              end(
                s.player_toShort,
                s.player_to,
                draft.end.ayah,
                (ayah) => onChanged(draft.withEnd(ayah)),
              ),
            ],
          ),
          Wrap(
            children: [
              _Whole(s.player_wholeSurah, () => onChanged(draft.wholeSurah())),
              _Whole(
                s.player_wholePage,
                () => onChanged(draft.wholePage(page)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Whole extends StatelessWidget {
  const _Whole(this.label, this.onPressed);

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AppButton(
    label,
    kind: AppButtonKind.text,
    small: true,
    onPressed: onPressed,
  );
}

class _Crossing extends StatelessWidget {
  const _Crossing({required this.draft, required this.onChanged});

  final RangeDraft draft;
  final ValueChanged<RangeDraft> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final ends = rangeLabel(context, draft.start, draft.end);
    Widget place(AyahIdentifier at) => AppText(
      ayahPlace(context, at),
      role: TextRole.caption,
      weight: FontWeight.w600,
      color: context.furqan.ink2,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        4,
        AppSpace.gutter,
        10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          AppText(ends, role: TextRole.row),
          AppText(
            s.player_crossing,
            role: TextRole.caption,
            color: context.furqan.ink2,
          ),
          CrossingLine(draft, label: ends),
          ExcludeSemantics(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                place(draft.start),
                if (draft.end.surah == draft.start.surah + 1)
                  place(AyahIdentifier(surah: draft.end.surah, ayah: 1)),
                place(draft.end),
              ],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: _Whole(
              s.player_wholeSurah,
              () => onChanged(draft.wholeSurah()),
            ),
          ),
        ],
      ),
    );
  }
}
