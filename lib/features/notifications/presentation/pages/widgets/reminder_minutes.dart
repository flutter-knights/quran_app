import 'package:flutter/material.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/core/widgets/controls/app_chip.dart';
import 'package:quran_app/core/widgets/controls/app_segmented.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';

class ReminderMinutes extends StatefulWidget {
  const ReminderMinutes({
    super.key,
    required this.minutes,
    required this.onChanged,
  });

  final int minutes;
  final ValueChanged<int>? onChanged;

  static const choices = [5, 10, 15, 30];

  @override
  State<ReminderMinutes> createState() => _ReminderMinutesState();
}

class _ReminderMinutesState extends State<ReminderMinutes> {
  late bool _other = !ReminderMinutes.choices.contains(widget.minutes);

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final wording = PrayerWording.of(context);
    final change = widget.onChanged;
    final minutes = widget.minutes;
    VoidCallback? step(int by) {
      final next = minutes + by;
      return change == null || PrayerAlert.clampMinutes(next) != next
          ? null
          : () => change(next);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.gutter,
        4,
        AppSpace.gutter,
        8,
      ),
      child: _other
          ? Row(
              spacing: 12,
              children: [
                Expanded(
                  child: AppText(
                    s.alert_otherRange,
                    role: TextRole.caption,
                    color: context.furqan.ink2,
                  ),
                ),
                AppStepper(
                  value: wording.digits(minutes),
                  semanticsValue: s.alert_chip(wording.before(minutes)),
                  decrease: step(-1),
                  increase: step(1),
                  decreaseLabel: s.alert_less,
                  increaseLabel: s.alert_more,
                ),
              ],
            )
          : Semantics(
              container: true,
              explicitChildNodes: true,
              label: s.alert_reminderTime,
              child: Wrap(
                spacing: 8,
                children: [
                  for (final choice in ReminderMinutes.choices)
                    AppChip(
                      wording.digits(choice),
                      semanticsLabel: s.alert_chip(wording.before(choice)),
                      enabled: change != null,
                      selected: choice == minutes,
                      onTap: () => change?.call(choice),
                    ),
                  AppChip(
                    s.alert_other,
                    semanticsLabel: joined(context, [
                      s.alert_other,
                      s.alert_otherRange,
                    ]),
                    enabled: change != null,
                    selected: false,
                    onTap: () => setState(() => _other = true),
                  ),
                ],
              ),
            ),
    );
  }
}
