import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';

ReliabilityStatus okStatus({
  bool notificationsEnabled = true,
  bool exactAlarmsAllowed = true,
  List<MissedAlert> missed = const [],
  List<MissedAlert> late = const [],
}) => ReliabilityStatus(
  notificationsEnabled: notificationsEnabled,
  channelBlocked: false,
  exactAlarmsAllowed: exactAlarmsAllowed,
  batteryUnrestricted: true,
  isXiaomi: false,
  usesAlarmClock: true,
  missed: missed,
  late: late,
);
