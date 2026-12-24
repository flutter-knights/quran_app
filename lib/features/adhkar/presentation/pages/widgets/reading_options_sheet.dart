import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../../config/theme/color_scheme.dart';
import '../../../../../config/theme/typography_styles.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/design/app_settings_tile.dart';
import '../../cubit/adhkar_prefs_cubit.dart';
import '../../utils/adhkar_labels.dart';

class ReadingOptionsSheet extends StatelessWidget {
  const ReadingOptionsSheet({super.key});

  static Future<bool?> show(BuildContext context) => showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black12,
    backgroundColor: context.colorScheme.surface,
    builder: (_) => const ReadingOptionsSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final scheme = context.colorScheme;
    final cubit = context.read<AdhkarPrefsCubit>();
    final AdhkarPrefs(:textStep, :autoAdvance) = context
        .watch<AdhkarPrefsCubit>()
        .state;
    final last = AdhkarPrefs.textScales.length - 1;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppSettingsTile(
              title: s.adhkar_textSize,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: s.adhkar_textSmaller,
                    onPressed: textStep == 0
                        ? null
                        : () => cubit.setTextStep(textStep - 1),
                    icon: const HugeIcon(
                      icon: HugeIcons.strokeRoundedMinusSign,
                    ),
                  ),
                  Text(
                    positionLabel(context, textStep + 1, last + 1),
                    style: TS.semi14.copyWith(color: scheme.onSurface),
                  ),
                  IconButton(
                    tooltip: s.adhkar_textLarger,
                    onPressed: textStep == last
                        ? null
                        : () => cubit.setTextStep(textStep + 1),
                    icon: const HugeIcon(icon: HugeIcons.strokeRoundedPlusSign),
                  ),
                ],
              ),
            ),
            AppSettingsTile(
              title: s.adhkar_autoAdvance,
              subtitle: s.adhkar_autoAdvanceBody,
              toggled: autoAdvance,
              onTap: () => cubit.setAutoAdvance(!autoAdvance),
              trailing: ExcludeSemantics(
                child: Switch(
                  value: autoAdvance,
                  onChanged: cubit.setAutoAdvance,
                ),
              ),
            ),
            AppSettingsTile(
              title: s.adhkar_restart,
              onTap: () => Navigator.pop(context, true),
              trailing: HugeIcon(
                icon: HugeIcons.strokeRoundedRefresh,
                size: 20,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
