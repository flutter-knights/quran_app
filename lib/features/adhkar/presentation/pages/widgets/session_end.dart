import 'package:flutter/material.dart';

import '../../../../../config/theme/theme_context.dart';
import '../../../../../core/helper functions/locale_helpers.dart';
import '../../../../../core/localization/pending_s.dart';
import '../../../../../core/widgets/controls/app_button.dart';
import '../../../../../core/widgets/controls/app_row.dart';
import '../../../../../core/widgets/type/app_text.dart';
import '../../../domain/entities/adhkar_category.dart';
import '../../../domain/entities/dhikr.dart';
import '../../../domain/entities/set_progress.dart';
import '../../utils/adhkar_labels.dart';
import '../../utils/adhkar_moment_context.dart';
import 'restart_question.dart';
import 'set_name.dart';

class SessionEnd extends StatelessWidget {
  const SessionEnd({
    super.key,
    this.titleKey,
    required this.category,
    required this.progress,
    required this.onGoTo,
  });

  final Key? titleKey;
  final AdhkarCategory category;
  final SetProgress? progress;
  final ValueChanged<Dhikr> onGoTo;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final left = progress?.leftIn(category.items) ?? const [];
    final moment = context.selectAdhkarMoment();
    final wording = prayerWording(context);
    const gutter = EdgeInsets.symmetric(horizontal: AppSpace.gutter);
    return ListView(
      primary: false,
      padding: const EdgeInsets.only(top: 14, bottom: 16),
      children: [
        Padding(
          padding: gutter,
          child: Semantics(
            key: titleKey,
            container: true,
            child: SetName(category.title),
          ),
        ),
        Padding(
          padding: gutter.copyWith(top: 10),
          child: AppText(
            left.isEmpty ? s.adhkar_endTitle : leftLabel(context, left.length),
            role: TextRole.title,
          ),
        ),
        if (left.isEmpty &&
            moment != null &&
            category.id == AdhkarCategoryId.afterPrayer)
          Padding(
            padding: gutter.copyWith(top: 2),
            child: AppText(
              s.adhkar_nextTime(
                wording.nameOn(moment.nextPrayer, moment.nextPrayerAt),
                wording.time(moment.nextPrayerAt),
              ),
              color: context.furqan.ink2,
            ),
          ),
        if (left.isNotEmpty) ...[
          const SizedBox(height: 16),
          const RowDivider(),
          RowGroup(
            children: [
              for (final dhikr in left)
                AppRow(
                  title: dhikr.title.of(context.langCode),
                  value: switch (progress!.countOf(dhikr)) {
                    0 => timesLabel(context, dhikr.count),
                    final count => positionLabel(context, count, dhikr.count),
                  },
                  chevron: true,
                  onTap: () => onGoTo(dhikr),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class SessionEndButtons extends StatefulWidget {
  const SessionEndButtons({
    super.key,
    required this.finished,
    required this.active,
    this.centered = false,
    required this.next,
    required this.onStartNext,
    required this.onFinishRest,
    required this.onBackToHub,
    required this.onRestart,
  });

  final bool finished;
  final bool active;
  final bool centered;
  final AdhkarCategory? next;
  final VoidCallback onStartNext;
  final VoidCallback onFinishRest;
  final VoidCallback onBackToHub;
  final VoidCallback onRestart;

  @override
  State<SessionEndButtons> createState() => _SessionEndButtonsState();
}

class _SessionEndButtonsState extends State<SessionEndButtons> {
  bool _asking = false;

  void _ask(bool asking) => setState(() => _asking = asking);

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final SessionEndButtons(
      :finished,
      :next,
      :onStartNext,
      :onFinishRest,
      :onBackToHub,
      :onRestart,
    ) = widget;
    final offersNext = finished && next != null;
    return AbsorbPointer(
      absorbing: !widget.active,
      child: Container(
        color: context.furqan.page,
        alignment: widget.centered ? Alignment.center : Alignment.topCenter,
        child: SingleChildScrollView(
          primary: false,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.gutter,
            24,
            AppSpace.gutter,
            16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              if (offersNext)
                AppButton(
                  s.adhkar_startNamed(next.title.of(context.langCode)),
                  expand: true,
                  onPressed: onStartNext,
                ),
              if (!finished)
                AppButton(
                  s.adhkar_finishRest,
                  expand: true,
                  onPressed: onFinishRest,
                ),
              AppButton(
                s.adhkar_backToHub,
                expand: true,
                kind: finished && !offersNext
                    ? AppButtonKind.solid
                    : AppButtonKind.text,
                onPressed: onBackToHub,
              ),
              if (finished)
                _asking
                    ? Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: RestartQuestion(
                          onRestart: () {
                            _ask(false);
                            onRestart();
                          },
                          onCancel: () => _ask(false),
                        ),
                      )
                    : AppButton(
                        s.adhkar_restart,
                        expand: true,
                        kind: AppButtonKind.text,
                        onPressed: () => _ask(true),
                      ),
            ],
          ),
        ),
      ),
    );
  }
}
