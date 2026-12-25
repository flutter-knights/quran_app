import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_icon_button.dart';
import 'package:quran_app/core/widgets/icons/app_icon.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/quran_playback/domain/services/playback_range_validator.dart';
import 'package:quran_app/features/quran_playback/presentation/widgets/player/number_field.dart';

class CountRow extends StatelessWidget {
  const CountRow({
    super.key,
    required this.label,
    required this.count,
    required this.endless,
    required this.onChanged,
  });

  final String label;
  final int count;
  final bool endless;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final stepper = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        AppIconButton(
          AppIcons.minus,
          label: s.player_less(label),
          onPressed: endless || count <= 1 ? null : () => onChanged(count - 1),
        ),
        if (endless)
          AppText(
            s.player_endless,
            role: TextRole.label,
            color: context.furqan.ink2,
          )
        else
          NumberField(
            value: count,
            label: s.player_type(label, count.toLocalized(context)),
            onChanged: onChanged,
          ),
        AppIconButton(
          AppIcons.plus,
          label: s.player_more(label),
          onPressed: endless || count >= PlaybackRangeValidator.maxRepeat
              ? null
              : () => onChanged(count + 1),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpace.gutter,
        end: 8,
        top: 3,
        bottom: 3,
      ),
      child: context.largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(label, role: TextRole.row),
                stepper,
              ],
            )
          : Row(
              children: [
                Expanded(child: AppText(label, role: TextRole.row)),
                stepper,
              ],
            ),
    );
  }
}
