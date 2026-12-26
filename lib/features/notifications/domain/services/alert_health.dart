import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';

enum AlertProblem {
  notifications,
  noTimes,
  ended,
  channel,
  exactAlarm,
  battery,
}

typedef AlertStep = ({AlertProblem problem, BlockedChannel? channel});

enum AlertHealth { ok, off, needsAction, mayBeLate, stopped, blocked }

List<AlertStep> alertSteps({
  required ReliabilityStatus status,
  required bool anyEnabled,
  required bool hasTimes,
  required DateTime now,
  required bool android,
}) {
  if (!anyEnabled) return const [];
  if (!status.notificationsEnabled) {
    return const [(problem: AlertProblem.notifications, channel: null)];
  }
  final until = status.scheduledUntil;
  return [
    if (!hasTimes)
      (problem: AlertProblem.noTimes, channel: null)
    else if (until == null ? android : until.isBefore(now))
      (problem: AlertProblem.ended, channel: null),
    if (status.blockedChannels.isEmpty && status.channelBlocked)
      (problem: AlertProblem.channel, channel: null),
    for (final channel in status.blockedChannels)
      (problem: AlertProblem.channel, channel: channel),
    if (!status.exactAlarmsAllowed)
      (problem: AlertProblem.exactAlarm, channel: null),
    if (status.batteryMatters && !status.batteryUnrestricted)
      (problem: AlertProblem.battery, channel: null),
  ];
}

AlertHealth alertHealth(
  ReliabilityStatus status,
  List<AlertStep> steps, {
  required bool anyEnabled,
}) => !anyEnabled
    ? AlertHealth.off
    : switch (steps.firstOrNull?.problem) {
        AlertProblem.notifications => AlertHealth.blocked,
        AlertProblem.noTimes || AlertProblem.ended => AlertHealth.stopped,
        AlertProblem.channel => AlertHealth.needsAction,
        AlertProblem.exactAlarm ||
        AlertProblem.battery => AlertHealth.mayBeLate,
        null when status.missed.isNotEmpty || status.late.isNotEmpty =>
          AlertHealth.mayBeLate,
        null => AlertHealth.ok,
      };
