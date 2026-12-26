import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran_app/config/theme/theme_context.dart';
import 'package:quran_app/core/helper%20functions/locale_helpers.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/core/widgets/controls/app_button.dart';
import 'package:quran_app/core/widgets/controls/app_row.dart';
import 'package:quran_app/core/widgets/feedback/app_snack.dart';
import 'package:quran_app/core/widgets/type/app_text.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';
import 'package:quran_app/features/home/presentation/utils/location_reload.dart';
import 'package:quran_app/features/home/presentation/widgets/location_sheet.dart';
import 'package:quran_app/features/notifications/domain/entities/system_settings_target.dart';
import 'package:quran_app/features/notifications/domain/services/alert_health.dart';
import 'package:quran_app/features/notifications/presentation/cubit/alerts_sync_cubit.dart';
import 'package:quran_app/features/notifications/presentation/cubit/reliability_cubit.dart';
import 'package:quran_app/features/notifications/presentation/utils/allow_notifications.dart';

Future<void> openPhoneSetting(
  BuildContext context,
  SystemSettingsTarget target, {
  String? channel,
}) async {
  final opened = await context.read<ReliabilityCubit>().openSettings(
    target,
    channel: channel,
  );
  if (!opened && context.mounted) {
    showAppSnack(context, PendingS.of(context).state_openFailed);
  }
}

class AlertSteps extends StatelessWidget {
  const AlertSteps(this.steps, {super.key});

  final List<AlertStep> steps;

  @override
  Widget build(BuildContext context) {
    final s = PendingS.of(context);
    final first = _wording(context, steps.first);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: context.furqan.sunken,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              18,
              AppSpace.gutter,
              20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                if (steps.length > 1)
                  AppText(
                    s.state_step(
                      1.toLocalized(context),
                      steps.length.toLocalized(context),
                    ),
                    role: TextRole.caption,
                    color: context.furqan.ink2,
                  ),
                AppText(first.title, role: TextRole.title, heading: true),
                AppText(first.why),
                if (first.how case final how?)
                  AppText(
                    how,
                    role: TextRole.caption,
                    color: context.furqan.ink2,
                  ),
                const SizedBox(height: 8),
                AppButton(first.action, expand: true, onPressed: first.run),
              ],
            ),
          ),
        ),
        for (final (i, step) in steps.indexed.skip(1)) ...[
          if (i > 1) const RowDivider(),
          _NextStep(
            number: (i + 1).toLocalized(context),
            wording: _wording(context, step),
          ),
        ],
      ],
    );
  }
}

typedef _Wording = ({
  String title,
  String why,
  String? how,
  String action,
  VoidCallback run,
});

_Wording _wording(BuildContext context, AlertStep step) {
  final s = PendingS.of(context);
  void open(SystemSettingsTarget target, {String? channel}) =>
      openPhoneSetting(context, target, channel: channel);
  void updateTimes() {
    reloadPrayerTimes(context);
    context.read<AlertsSyncCubit>().requestSync();
  }

  final channel = step.channel;
  final channelName = channel?.name ?? s.rel_notifications;
  return switch (step.problem) {
    AlertProblem.notifications => (
      title: s.rel_notifications,
      why: s.state_notificationsWhy,
      how: null,
      action: s.times_allow,
      run: () => allowNotifications(context),
    ),
    AlertProblem.noTimes
        when context.read<LocationCubit>().state.saved == null =>
      (
        title: s.state_noTimesTitle,
        why: s.state_noTimesWhy,
        how: null,
        action: s.place_find,
        run: () => showLocationSheet(context),
      ),
    AlertProblem.noTimes => (
      title: s.state_noTimesTitle,
      why: s.alerts_statusNoTimes,
      how: null,
      action: s.state_updateTimes,
      run: updateTimes,
    ),
    AlertProblem.ended => (
      title: s.state_ended,
      why: s.state_endedWhy,
      how: null,
      action: s.state_updateTimes,
      run: updateTimes,
    ),
    AlertProblem.channel => (
      title: s.state_blockedTitle(channelName),
      why: s.state_blockedWhy(channelName),
      how: s.state_blockedHow(channelName),
      action: s.rel_openSettings,
      run: () => channel == null
          ? open(SystemSettingsTarget.notifications)
          : open(SystemSettingsTarget.channel, channel: channel.id),
    ),
    AlertProblem.exactAlarm => (
      title: s.rel_exactAlarms,
      why: s.state_exactWhy,
      how: s.state_exactHow,
      action: s.rel_openSettings,
      run: () => open(SystemSettingsTarget.exactAlarm),
    ),
    AlertProblem.battery => (
      title: s.rel_battery,
      why: s.state_batteryWhy,
      how: s.state_batteryHow,
      action: s.rel_openSettings,
      run: () => open(SystemSettingsTarget.battery),
    ),
  };
}

class _NextStep extends StatelessWidget {
  const _NextStep({required this.number, required this.wording});

  final String number;
  final _Wording wording;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: 12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 30),
            child: AppText(
              number,
              role: TextRole.row,
              color: context.furqan.ink2,
              align: TextAlign.center,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(wording.title, role: TextRole.heading),
                AppText(
                  [wording.why, ?wording.how].join(' '),
                  role: TextRole.caption,
                  color: context.furqan.ink2,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
