import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/notifications/domain/entities/reliability_status.dart';
import 'package:quran_app/features/notifications/domain/services/alert_health.dart';

import '../../../../support/reliability_fixture.dart';

void main() {
  final now = DateTime.now();
  const adhan = (id: 'prayer_adhan_channel', name: 'الأذان');

  (AlertHealth, String) check(
    ReliabilityStatus status, {
    bool anyEnabled = true,
    bool hasTimes = true,
    bool android = true,
  }) {
    final steps = alertSteps(
      status: status,
      anyEnabled: anyEnabled,
      hasTimes: hasTimes,
      now: now,
      android: android,
    );
    return (
      alertHealth(status, steps, anyEnabled: anyEnabled),
      steps.map((step) => step.problem.name).join(' '),
    );
  }

  test('nothing to fix is working', () {
    expect(check(okStatus()), (AlertHealth.ok, ''));
  });

  test('notifications off is the only step, whatever else is wrong', () {
    expect(
      check(
        okStatus(
          notificationsEnabled: false,
          exactAlarmsAllowed: false,
          blockedChannels: [adhan],
        ),
        hasTimes: false,
      ),
      (AlertHealth.blocked, 'notifications'),
    );
  });

  test('steps come in the order they matter', () {
    expect(
      check(
        okStatus(
          isXiaomi: true,
          exactAlarmsAllowed: false,
          batteryUnrestricted: false,
          blockedChannels: [adhan],
          scheduledFor: const Duration(days: -1),
        ),
      ),
      (AlertHealth.stopped, 'ended channel exactAlarm battery'),
    );
  });

  test('without times the step is the location, not the ended schedule', () {
    expect(
      check(okStatus(scheduledFor: const Duration(days: -1)), hasTimes: false),
      (AlertHealth.stopped, 'noTimes'),
    );
  });

  test('each blocked category is its own step', () {
    const tone = (id: 'prayer_alert_tone_v2', name: 'نغمة');
    final steps = alertSteps(
      status: okStatus(blockedChannels: [adhan, tone]),
      anyEnabled: true,
      hasTimes: true,
      now: now,
      android: true,
    );
    expect(steps.map((s) => s.channel), [adhan, tone]);
  });

  test('a restricted battery is a step on Xiaomi or without alarm clocks', () {
    const battery = (AlertHealth.mayBeLate, 'battery');
    expect(check(okStatus(batteryUnrestricted: false)), (AlertHealth.ok, ''));
    expect(
      check(okStatus(batteryUnrestricted: false, isXiaomi: true)),
      battery,
    );
    expect(
      check(okStatus(batteryUnrestricted: false, usesAlarmClock: false)),
      battery,
    );
  });

  test('a missed or late alert is never shown as working', () {
    final alert = MissedAlert(prayer: PrayerName.asr, at: now, lateMinutes: 47);
    for (final status in [
      okStatus(missed: [alert]),
      okStatus(late: [alert]),
    ]) {
      expect(check(status), (AlertHealth.mayBeLate, ''));
    }
  });

  test('all prayers off asks for nothing', () {
    expect(check(okStatus(notificationsEnabled: false), anyEnabled: false), (
      AlertHealth.off,
      '',
    ));
  });

  test('an iPhone without a stored date is not called ended', () {
    const ios = ReliabilityStatus.ios(notificationsEnabled: true);
    expect(check(ios, android: false), (AlertHealth.ok, ''));
    expect(check(ios), (AlertHealth.stopped, 'ended'));
  });
}
