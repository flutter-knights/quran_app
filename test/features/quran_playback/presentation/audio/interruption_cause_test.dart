import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/features/quran_playback/domain/entities/pause_cause.dart';
import 'package:quran_app/features/quran_playback/presentation/audio/interruption_cause.dart';

const _timings = {
  PrayerName.fajr: '05:14',
  PrayerName.sunrise: '06:45',
  PrayerName.dhuhr: '11:55',
  PrayerName.asr: '14:42',
  PrayerName.maghrib: '17:03',
  PrayerName.isha: '18:26',
};

void main() {
  Future<PauseCause> at(
    int hour,
    int minute,
    int second, {
    bool inCall = false,
    int momentMinutesAgo = 0,
  }) {
    final now = DateTime(2026, 12, 25, hour, minute, second);
    return findInterruptionCause(
      moment: PrayerMoment.at(
        now.subtract(Duration(minutes: momentMinutesAgo)),
        _timings,
      ),
      now: now,
      inCall: () async => inCall,
    );
  }

  test('a sound at the prayer time is the adhan', () async {
    expect(await at(14, 42, 3), const PauseCause.adhan(PrayerName.asr));
    expect(
      await at(14, 42, 3, momentMinutesAgo: 1),
      const PauseCause.adhan(PrayerName.asr),
    );
  });

  test('sunrise has no adhan', () async {
    expect(await at(6, 45, 5), const PauseCause(PauseReason.otherSound));
  });

  test('a call is named, at any time', () async {
    expect(
      await at(16, 0, 0, inCall: true),
      const PauseCause(PauseReason.call),
    );
  });

  test('anything else is another sound', () async {
    expect(await at(16, 0, 0), const PauseCause(PauseReason.otherSound));
    expect(
      await findInterruptionCause(
        moment: null,
        now: DateTime(2026),
        inCall: () async => false,
      ),
      const PauseCause(PauseReason.otherSound),
    );
  });
}
