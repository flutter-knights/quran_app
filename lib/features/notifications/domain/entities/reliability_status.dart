import 'package:equatable/equatable.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';

class MissedAlert extends Equatable {
  final PrayerName prayer;
  final DateTime at;
  final int lateMinutes;

  const MissedAlert({
    required this.prayer,
    required this.at,
    this.lateMinutes = 0,
  });

  @override
  List<Object?> get props => [prayer, at, lateMinutes];
}

typedef BlockedChannel = ({String id, String name});

class ReliabilityStatus extends Equatable {
  final bool notificationsEnabled;
  final bool channelBlocked;
  final bool exactAlarmsAllowed;
  final bool batteryUnrestricted;
  final bool isXiaomi;
  final bool usesAlarmClock;
  final DateTime? scheduledUntil;
  final DateTime? snapshotUntil;
  final List<MissedAlert> missed;
  final List<MissedAlert> late;
  final List<BlockedChannel> blockedChannels;
  final List<BlockedChannel> blockedUnusedChannels;
  final String? blockedStripChannel;

  const ReliabilityStatus({
    required this.notificationsEnabled,
    required this.channelBlocked,
    required this.exactAlarmsAllowed,
    required this.batteryUnrestricted,
    required this.isXiaomi,
    required this.usesAlarmClock,
    this.scheduledUntil,
    this.snapshotUntil,
    this.missed = const [],
    this.late = const [],
    this.blockedChannels = const [],
    this.blockedUnusedChannels = const [],
    this.blockedStripChannel,
  });

  const ReliabilityStatus.ios({
    required this.notificationsEnabled,
    this.scheduledUntil,
  }) : channelBlocked = false,
       exactAlarmsAllowed = true,
       batteryUnrestricted = true,
       isXiaomi = false,
       usesAlarmClock = false,
       snapshotUntil = null,
       missed = const [],
       late = const [],
       blockedChannels = const [],
       blockedUnusedChannels = const [],
       blockedStripChannel = null;

  static const _channelIds = {
    PrayerSound.adhan: ['prayer_adhan_channel', 'prayer_alert_tone_v2'],
    PrayerSound.tone: ['prayer_alert_tone_v2'],
    PrayerSound.vibrate: ['prayer_alert_vibrate_v2'],
    PrayerSound.silent: ['prayer_alert_silent_v2'],
  };

  static const _reminderIds = {
    ReminderSound.tone: 'prayer_reminder_tone_v2',
    ReminderSound.vibrate: 'prayer_reminder_channel',
    ReminderSound.silent: 'prayer_reminder_silent_v2',
  };

  bool get batteryMatters => isXiaomi || !usesAlarmClock;

  List<BlockedChannel> _blocked(Iterable<String> ids) => [
    for (final id in ids)
      ...blockedChannels
          .followedBy(blockedUnusedChannels)
          .where((channel) => channel.id == id),
  ];

  List<BlockedChannel> _blockedOf(PrayerSound sound) =>
      _blocked(_channelIds[sound]!);

  BlockedChannel? blockedChannelOf(PrayerSound sound) =>
      _blockedOf(sound).firstOrNull;

  BlockedChannel? blockedAmong(Iterable<PrayerAlert> alerts) => alerts
      .where((alert) => alert.enabled)
      .expand(
        (alert) => _blocked([
          ..._channelIds[alert.sound]!.take(alert.ringInSilent ? 1 : 2),
          if (alert.effectiveReminderMinutes != null)
            _reminderIds[alert.reminderSound]!,
        ]),
      )
      .firstOrNull;

  bool delivers(PrayerSound sound) =>
      notificationsEnabled && _blocked([_channelIds[sound]!.first]).isEmpty;

  bool blocks(PrayerSound sound) =>
      !notificationsEnabled ||
      _blockedOf(sound).length == _channelIds[sound]!.length;

  ReliabilityStatus copyWith({
    bool? notificationsEnabled,
    bool? channelBlocked,
    bool? exactAlarmsAllowed,
    bool? batteryUnrestricted,
    bool? isXiaomi,
    bool? usesAlarmClock,
    DateTime? scheduledUntil,
    bool clearScheduledUntil = false,
    DateTime? snapshotUntil,
    List<MissedAlert>? missed,
    List<MissedAlert>? late,
    List<BlockedChannel>? blockedChannels,
    List<BlockedChannel>? blockedUnusedChannels,
    String? blockedStripChannel,
  }) {
    return ReliabilityStatus(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      channelBlocked: channelBlocked ?? this.channelBlocked,
      exactAlarmsAllowed: exactAlarmsAllowed ?? this.exactAlarmsAllowed,
      batteryUnrestricted: batteryUnrestricted ?? this.batteryUnrestricted,
      isXiaomi: isXiaomi ?? this.isXiaomi,
      usesAlarmClock: usesAlarmClock ?? this.usesAlarmClock,
      scheduledUntil: clearScheduledUntil
          ? null
          : scheduledUntil ?? this.scheduledUntil,
      snapshotUntil: snapshotUntil ?? this.snapshotUntil,
      missed: missed ?? this.missed,
      late: late ?? this.late,
      blockedChannels: blockedChannels ?? this.blockedChannels,
      blockedUnusedChannels:
          blockedUnusedChannels ?? this.blockedUnusedChannels,
      blockedStripChannel: blockedStripChannel ?? this.blockedStripChannel,
    );
  }

  @override
  List<Object?> get props => [
    notificationsEnabled,
    channelBlocked,
    exactAlarmsAllowed,
    batteryUnrestricted,
    isXiaomi,
    usesAlarmClock,
    scheduledUntil,
    snapshotUntil,
    missed,
    late,
    blockedChannels,
    blockedUnusedChannels,
    blockedStripChannel,
  ];
}
