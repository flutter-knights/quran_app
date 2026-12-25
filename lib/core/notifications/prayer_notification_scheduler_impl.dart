import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/notifications/data/services/ios_alert_plan.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:timezone/timezone.dart' as tz;

class PrayerNotificationSchedulerImpl implements PrayerNotificationScheduler {
  final FlutterLocalNotificationsPlugin _plugin;
  final DateTime Function() _now;
  final _opened = StreamController<void>.broadcast();
  bool _initialized = false;
  bool _launchedByAlert = false;

  PrayerNotificationSchedulerImpl({
    FlutterLocalNotificationsPlugin? plugin,
    DateTime Function() now = DateTime.now,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _now = now;

  static const String _fajrChannelId = 'prayer_fajr_channel';
  static const String _standardChannelId = 'prayer_standard_channel';
  static const String _legacyChannelId = 'prayer_times_channel';

  @override
  Future<bool?> requestNotificationsPermission() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      return androidPlugin.requestNotificationsPermission();
    }
    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return iosPlugin?.requestPermissions(
      alert: true,
      badge: false,
      sound: true,
    );
  }

  @override
  Future<bool> areNotificationsEnabled() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin != null) {
      return await androidPlugin.areNotificationsEnabled() ?? false;
    }
    final iosPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final granted = await iosPlugin?.checkPermissions().then(
      (p) => p?.isAlertEnabled,
    );
    return granted ?? false;
  }

  @override
  Future<void> init() async {
    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat_alfurqan'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (_) => _opened.add(null),
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      _launchedByAlert = true;
      _opened.add(null);
    }

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    // One-time migration: drop the legacy single-sound channel. No-op if absent.
    await androidPlugin?.deleteNotificationChannel(channelId: _legacyChannelId);
    await androidPlugin?.deleteNotificationChannel(channelId: _fajrChannelId);
    await androidPlugin?.deleteNotificationChannel(
      channelId: _standardChannelId,
    );

    _initialized = true;
  }

  @override
  Future<DateTime?> scheduleAlerts({
    required List<PrayerTimes> days,
    required Map<PrayerName, PrayerAlert> alerts,
    required String localeCode,
  }) async {
    if (!_initialized) throw StateError('scheduleAlerts called before init');
    await cancelAll();
    final requests = planIosAlerts(
      days: days,
      alerts: alerts,
      localeCode: localeCode,
      now: DateTime.now(),
    );
    DateTime? lastAdhan;
    var scheduled = 0;
    for (final request in requests) {
      try {
        await _plugin.zonedSchedule(
          id: request.id,
          title: request.title,
          body: request.body,
          scheduledDate: tz.TZDateTime.from(request.at, tz.UTC),
          notificationDetails: _details(request.sound),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
        scheduled++;
        if (!request.isReminder &&
            (lastAdhan == null || request.at.isAfter(lastAdhan))) {
          lastAdhan = request.at;
        }
      } catch (e) {
        debugPrint('[PrayerNotif] schedule failed for id=${request.id}: $e');
      }
    }
    debugPrint(
      '[PrayerNotif] scheduled $scheduled of ${requests.length}, '
      'last adhan $lastAdhan',
    );
    return lastAdhan;
  }

  @override
  Stream<void> get openedAlerts async* {
    if (_launchedByAlert) {
      _launchedByAlert = false;
      yield null;
    }
    yield* _opened.stream;
  }

  @override
  Future<void> cancelTestNotification() => _plugin.cancel(id: iosTestAlertId);

  @override
  Future<void> cancelAll() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (isIosAlertId(request.id)) await _plugin.cancel(id: request.id);
    }
  }

  @override
  Future<void> scheduleTestNotification({
    required PrayerName prayer,
    required PrayerAlert alert,
    required String localeCode,
    Duration delay = const Duration(seconds: 30),
  }) async {
    if (!_initialized) throw StateError('scheduleTestNotification before init');
    final fireAt = _now().add(delay);
    final request = planIosTestAlert(
      prayer: prayer,
      alert: alert,
      localeCode: localeCode,
      at: fireAt,
    );
    await _plugin.zonedSchedule(
      id: request.id,
      title: request.title,
      body: request.body,
      scheduledDate: tz.TZDateTime.from(fireAt, tz.UTC),
      notificationDetails: _details(request.sound),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
    debugPrint('[PrayerNotif] test scheduled at $fireAt');
  }

  NotificationDetails _details(IosSound sound) => NotificationDetails(
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: sound.audible,
      sound: sound.file,
    ),
  );
}
