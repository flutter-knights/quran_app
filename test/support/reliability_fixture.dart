import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';

ReliabilityStatus okStatus({
  bool notificationsEnabled = true,
  bool exactAlarmsAllowed = true,
  bool batteryUnrestricted = true,
  bool isXiaomi = false,
  bool usesAlarmClock = true,
  Duration scheduledFor = const Duration(days: 28),
  List<BlockedChannel> blockedChannels = const [],
  List<MissedAlert> missed = const [],
  List<MissedAlert> late = const [],
}) => ReliabilityStatus(
  notificationsEnabled: notificationsEnabled,
  channelBlocked: blockedChannels.isNotEmpty,
  exactAlarmsAllowed: exactAlarmsAllowed,
  batteryUnrestricted: batteryUnrestricted,
  isXiaomi: isXiaomi,
  usesAlarmClock: usesAlarmClock,
  scheduledUntil: DateTime.now().add(scheduledFor),
  blockedChannels: blockedChannels,
  missed: missed,
  late: late,
);
