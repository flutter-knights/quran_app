import 'dart:async';

import 'package:flutter/services.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_window.dart';

class PlatformNotImplementedException implements Exception {
  final String method;
  const PlatformNotImplementedException(this.method);
  @override
  String toString() =>
      'PlatformNotImplementedException: no native handler for "$method"';
}

abstract class NotificationsNativeDataSource {
  Future<void> enableStrip(PrayerStripWindow window);
  Future<void> disableStrip();
  Future<void> scheduleDailyAdhans({
    required List<Map<String, dynamic>> days,
    required Map<String, Map<String, Object>> alerts,
    required String localeCode,
  });
  Future<void> schedulePrayerReminders({
    required List<Map<String, dynamic>> days,
    required Map<String, Map<String, Object>> reminders,
    required String localeCode,
  });
  Future<void> scheduleTestAdhan({
    Duration delay = const Duration(seconds: 30),
    String localeCode = 'en',
    required String prayer,
    required String sound,
    required bool ringInSilent,
  });
  Future<void> cancelTestAdhan();
  Future<Map<String, Object?>> getReliabilityStatus();
  Future<void> ackMissed({required int upTo});
  Future<bool> openSystemSettings(String target, {String? channel});
  Future<void> previewSound({required String sound, required String prayer});
  Future<void> stopPreview();
  Stream<({String sound, bool failed})> get previewEnded;
  Stream<String> get testAdhan;
  Stream<String> get opened;
  Future<String?> takeOpened();
}

class NotificationsNativeDataSourceImpl
    implements NotificationsNativeDataSource {
  static const channelName = 'quran_app/notifications';
  static const MethodChannel _channel = MethodChannel(channelName);

  late final StreamController<MethodCall> _calls = StreamController.broadcast(
    onListen: () => _channel.setMethodCallHandler((call) async {
      _calls.add(call);
    }),
  );

  Stream<String> _texts(String method, String key) =>
      _calls.stream.where((call) => call.method == method).expand((call) {
        final value = (call.arguments as Map?)?[key];
        return [if (value is String) value];
      });

  @override
  Stream<({String sound, bool failed})> get previewEnded => _calls.stream
      .where((call) => call.method == 'previewEnded')
      .expand(
        (call) => [
          if (call.arguments case {'sound': final String sound} && final end)
            (sound: sound, failed: end['failed'] == true),
        ],
      );

  @override
  Stream<String> get testAdhan => _texts('testAdhan', 'event');

  @override
  Stream<String> get opened => _texts('opened', 'destination');

  @override
  Future<String?> takeOpened() async {
    try {
      return await _channel.invokeMethod<String>('takeOpened');
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> _invoke(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      throw PlatformNotImplementedException(method);
    }
  }

  @override
  Future<void> enableStrip(PrayerStripWindow window) =>
      _invoke('enableStrip', window.toJson());

  @override
  Future<void> disableStrip() => _invoke('disableStrip');

  @override
  Future<void> scheduleDailyAdhans({
    required List<Map<String, dynamic>> days,
    required Map<String, Map<String, Object>> alerts,
    required String localeCode,
  }) => _invoke('scheduleDailyAdhans', {
    'days': days,
    'alerts': alerts,
    'localeCode': localeCode,
  });

  @override
  Future<void> schedulePrayerReminders({
    required List<Map<String, dynamic>> days,
    required Map<String, Map<String, Object>> reminders,
    required String localeCode,
  }) => _invoke('schedulePrayerReminders', {
    'days': days,
    'reminders': reminders,
    'localeCode': localeCode,
  });

  @override
  Future<void> scheduleTestAdhan({
    Duration delay = const Duration(seconds: 30),
    String localeCode = 'en',
    required String prayer,
    required String sound,
    required bool ringInSilent,
  }) => _invoke('scheduleTestAdhan', {
    'delaySeconds': delay.inSeconds,
    'localeCode': localeCode,
    'prayer': prayer,
    'sound': sound,
    'ringInSilent': ringInSilent,
  });

  @override
  Future<void> cancelTestAdhan() => _invoke('cancelTestAdhan');

  @override
  Future<Map<String, Object?>> getReliabilityStatus() async {
    try {
      return await _channel.invokeMapMethod<String, Object?>(
            'getReliabilityStatus',
          ) ??
          {};
    } on MissingPluginException {
      throw const PlatformNotImplementedException('getReliabilityStatus');
    }
  }

  @override
  Future<void> ackMissed({required int upTo}) =>
      _invoke('ackMissed', {'upTo': upTo});

  @override
  Future<bool> openSystemSettings(String target, {String? channel}) async {
    try {
      return await _channel.invokeMethod<bool>('openSystemSettings', {
            'target': target,
            'channel': ?channel,
          }) ??
          true;
    } on MissingPluginException {
      throw const PlatformNotImplementedException('openSystemSettings');
    }
  }

  @override
  Future<void> previewSound({required String sound, required String prayer}) =>
      _invoke('previewSound', {'sound': sound, 'prayer': prayer});

  @override
  Future<void> stopPreview() => _invoke('stopPreview');
}
