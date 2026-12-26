import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';
import 'package:quran_app/features/notifications/domain/services/next_alert.dart';

void main() {
  const today = {
    PrayerName.fajr: '05:15',
    PrayerName.sunrise: '06:48',
    PrayerName.dhuhr: '11:55',
    PrayerName.asr: '14:43',
    PrayerName.maghrib: '17:02',
    PrayerName.isha: '18:25',
  };
  final tomorrow = {...today, PrayerName.fajr: '05:16'};
  final all = {for (final prayer in alertPrayers) prayer: PrayerAlert()};

  NextAlert? at(int hour, int minute, {Map<PrayerName, PrayerAlert>? alerts}) =>
      nextAlert(
        now: DateTime(2026, 12, 25, hour, minute),
        today: today,
        tomorrow: tomorrow,
        alerts: alerts ?? all,
      );

  test('is the first enabled prayer still ahead, never sunrise', () {
    expect(at(5, 30)!.prayer, PrayerName.dhuhr);
    expect(at(14, 43)!.prayer, PrayerName.maghrib);
    expect(
      at(
        12,
        0,
        alerts: {...all, PrayerName.asr: PrayerAlert(enabled: false)},
      )!.prayer,
      PrayerName.maghrib,
    );
  });

  test('after Isha it is tomorrow, with tomorrow\'s own time', () {
    final next = at(20, 0)!;
    expect(
      (next.prayer, next.at),
      (PrayerName.fajr, DateTime(2026, 12, 26, 5, 16)),
    );
  });

  test('just after midnight it can still be the Isha of the evening', () {
    const north = {
      PrayerName.fajr: '02:40',
      PrayerName.sunrise: '04:30',
      PrayerName.dhuhr: '13:10',
      PrayerName.asr: '17:30',
      PrayerName.maghrib: '21:50',
      PrayerName.isha: '00:20',
    };
    final next = nextAlert(
      now: DateTime(2026, 12, 25, 0, 10),
      today: north,
      alerts: all,
    )!;
    expect(
      (next.prayer, next.at),
      (PrayerName.isha, DateTime(2026, 12, 25, 0, 20)),
    );
  });

  test('a Maghrib at noon in the polar night is not moved a day', () {
    const polar = {
      PrayerName.fajr: '07:24',
      PrayerName.sunrise: '12:43',
      PrayerName.dhuhr: '12:43',
      PrayerName.asr: '13:10',
      PrayerName.maghrib: '12:43',
      PrayerName.isha: '17:49',
    };
    final next = nextAlert(
      now: DateTime(2026, 12, 25, 14),
      today: polar,
      alerts: all,
    )!;
    expect(
      (next.prayer, next.at),
      (PrayerName.isha, DateTime(2026, 12, 25, 17, 49)),
    );
  });

  test('is null when every prayer is off or times cannot be read', () {
    expect(
      at(
        12,
        0,
        alerts: {
          for (final prayer in alertPrayers)
            prayer: PrayerAlert(enabled: false),
        },
      ),
      isNull,
    );
    expect(
      nextAlert(now: DateTime(2026, 12, 25), today: const {}, alerts: all),
      isNull,
    );
  });
}
