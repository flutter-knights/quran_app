import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/controls/app_row.dart';
import '../../../../../core/widgets/controls/app_tap.dart';
import '../../../../../core/widgets/icons/app_icon.dart';
import '../../../../../core/widgets/layout/app_sheet.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../../domain/entities/dhikr.dart';
import '../../../domain/usecases/phrase_cuts.dart';
import '../../cubit/adhkar_prefs_cubit.dart';
import 'dhikr_view.dart';
import 'restart_question.dart';
import 'package:quran_app/core/widgets/layout/ease_size.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';

class ReadingOptionsSheet extends StatefulWidget {
  const ReadingOptionsSheet({
    super.key,
    required this.dhikr,
    required this.counting,
    required this.canRestart,
  });

  final Dhikr dhikr;
  final bool counting;
  final bool canRestart;

  static Future<bool?> show(
    BuildContext context, {
    required Dhikr dhikr,
    bool counting = false,
    bool canRestart = false,
  }) => showAppSheet(
    context,
    builder: (_) => ReadingOptionsSheet(
      dhikr: dhikr,
      counting: counting,
      canRestart: canRestart,
    ),
  );

  @override
  State<ReadingOptionsSheet> createState() => _ReadingOptionsSheetState();
}

class _ReadingOptionsSheetState extends State<ReadingOptionsSheet> {
  bool _asking = false;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final prefs = context.watch<AdhkarPrefsCubit>();
    return AppSheet(
      title: s.adhkar_options,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              0,
              AppSpace.gutter,
              14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppText(s.adhkar_textSize, role: TextRole.label),
                const SizedBox(height: 8),
                _Sample(dhikr: widget.dhikr, scale: prefs.state.textScale),
                const SizedBox(height: 12),
                _Sizes(step: prefs.state.textStep, onStep: prefs.setTextStep),
              ],
            ),
          ),
          if (widget.counting) ...[
            const RowDivider(),
            SwitchRow(
              title: s.adhkar_autoAdvance,
              subtitle: s.adhkar_autoAdvanceBody,
              value: prefs.state.autoAdvance,
              onChanged: prefs.setAutoAdvance,
            ),
            const RowDivider(),
            SwitchRow(
              title: s.adhkar_vibration,
              subtitle: s.adhkar_vibrationBody,
              value: context.select(
                (SettingsCubit c) => c.state.settingsModel.haptics,
              ),
              onChanged: context.read<SettingsCubit>().updateHaptics,
            ),
          ],
          if (widget.canRestart) ...[
            const RowDivider(),
            EaseSize(
              child: _asking
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.gutter,
                        vertical: 12,
                      ),
                      child: RestartQuestion(
                        onRestart: () => Navigator.pop(context, true),
                        onCancel: () => setState(() => _asking = false),
                      ),
                    )
                  : AppRow(
                      title: s.adhkar_restart,
                      subtitle: s.adhkar_clearsCounts,
                      trailing: const AppIcon(AppIcons.refresh),
                      onTap: () => setState(() => _asking = true),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Sample extends StatelessWidget {
  const _Sample({required this.dhikr, required this.scale});

  final Dhikr dhikr;
  final double scale;

  static const _lines = 2;
  static const _minHeight = 88.0;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: dhikrMaxTextScale);
    ({int lines, double height}) largest(String words, double width) {
      final painter = TextPainter(
        text: TextSpan(
          text: words,
          style: AppType.dhikr.scaled(AdhkarPrefs.textScales.last),
        ),
        textDirection: TextDirection.rtl,
        textScaler: scaler,
        locale: const Locale('ar'),
      )..layout(maxWidth: width);
      final size = (
        lines: painter.computeLineMetrics().length,
        height: painter.height,
      );
      painter.dispose();
      return size;
    }

    return ExcludeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: context.furqan.sunken,
          borderRadius: BorderRadius.circular(AppRadius.r3),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            final words = longestCut(
              dhikrCuts(dhikr),
              (cut) => largest(cut, box.maxWidth).lines <= _lines,
            );
            return Container(
              height: max(_minHeight, largest(words, box.maxWidth).height),
              alignment: Alignment.center,
              child: Text(
                words,
                locale: const Locale('ar'),
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                textScaler: scaler,
                style: AppType.dhikr
                    .scaled(scale)
                    .copyWith(color: context.furqan.ink),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Sizes extends StatelessWidget {
  const _Sizes({required this.step, required this.onStep});

  final int step;
  final ValueChanged<int> onStep;

  static const _letter = 'ذ';
  static const _sizes = [20.0, 24.0, 29.0, 34.0, 38.0];

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final c = context.furqan;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      child: Row(
        spacing: 8,
        children: [
          for (final (index, size) in _sizes.indexed)
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                inMutuallyExclusiveGroup: true,
                checked: index == step,
                label: s.adhkar_sizeStep(
                  (index + 1).toLocalized(context),
                  _sizes.length.toLocalized(context),
                ),
                excludeSemantics: true,
                onTap: () => onStep(index),
                child: AppTap(
                  onTap: () => onStep(index),
                  color: index == step ? c.solid : c.solid.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(AppRadius.r2),
                  child: Container(
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.r2),
                      border: index == step
                          ? null
                          : Border.all(color: c.lineStrong, width: 1.5),
                    ),
                    child: Text(
                      _letter,
                      textScaler: TextScaler.noScaling,
                      style: AppType.dhikr
                          .scaled(size / AppType.dhikr.fontSize!)
                          .copyWith(
                            height: 1,
                            color: index == step ? c.onSolid : c.ink,
                          ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
