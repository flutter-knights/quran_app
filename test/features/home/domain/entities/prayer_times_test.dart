import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';

import '../../prayer_day_fixtures.dart';

void main() {
  test('an Isha after midnight is on the next date', () {
    final day = prayerDayOf(
      '12-06-2026',
      timings: {
        ...fridayTimings,
        PrayerName.maghrib: '22:41',
        PrayerName.isha: '00:10',
      },
    );
    expect(day.at(PrayerName.maghrib), DateTime(2026, 6, 12, 22, 41));
    expect(day.at(PrayerName.isha), DateTime(2026, 6, 13, 0, 10));
  });

  test('a missing time leaves the others readable', () {
    final day = prayerDayOf('12-06-2026', timings: {PrayerName.asr: '15:20'});
    expect(day.at(PrayerName.asr), DateTime(2026, 6, 12, 15, 20));
    expect(day.at(PrayerName.fajr), isNull);
  });
}
