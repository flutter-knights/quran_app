import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/helper%20functions/time_helpers.dart';
import 'package:quran_app/features/home/data/models/prayer_times_model.dart';

void main() {
  test('throws FormatException when timings missing', () {
    expect(
      () => PrayerTimesModel.fromJson({'date': {}}),
      throwsA(isA<FormatException>()),
    );
  });

  test('throws FormatException when a prayer timing key is missing', () {
    final json = {
      'timings': {'Fajr': '05:00 (UTC)'}, // missing the rest
      'date': {
        'hijri': {
          'month': {'ar': 'x', 'en': 'x'},
          'weekday': {'ar': 'x', 'en': 'x'},
          'day': '1',
          'year': '1447',
        },
        'gregorian': {'date': '30-05-2026'},
      },
    };
    expect(
      () => PrayerTimesModel.fromJson(json),
      throwsA(isA<FormatException>()),
    );
  });

  test('parses a well-formed payload', () {
    final json = {
      'timings': {
        'Fajr': '05:00 (EEST)',
        'Sunrise': '06:00 (UTC)',
        'Dhuhr': '12:00 (UTC)',
        'Asr': '15:00 (UTC)',
        'Maghrib': '18:00 (UTC)',
        'Isha': '19:30 (UTC)',
      },
      'date': {
        'hijri': {
          'month': {'ar': 'x', 'en': 'x'},
          'weekday': {'ar': 'x', 'en': 'x'},
          'day': '1',
          'year': '1447',
        },
        'gregorian': {'date': '30-05-2026'},
      },
    };
    final model = PrayerTimesModel.fromJson(json);
    expect(model.key, '30-05-2026');
    expect(model.timings.values, [
      '05:00',
      '06:00',
      '12:00',
      '15:00',
      '18:00',
      '19:30',
    ]);
  });

  test('a time that cannot be read is never stored', () {
    expect(() => 'null'.clockTime(), throwsFormatException);
    expect(() => '(UTC)'.clockTime(), throwsFormatException);
  });

  test('reads times with an offset, also past midnight', () {
    Map<String, dynamic> answer(String offset) => {
      'timings': {
        'Fajr': '2026-06-01T02:40:00$offset',
        'Sunrise': '2026-06-01T04:45:00$offset',
        'Dhuhr': '2026-06-01T13:00:00$offset',
        'Asr': '2026-06-01T17:20:00$offset',
        'Maghrib': '2026-06-01T21:10:00$offset',
        'Isha': '2026-06-02T00:15:00$offset',
      },
      'date': {
        'hijri': {
          'month': {'ar': 'x', 'en': 'x'},
          'weekday': {'ar': 'x', 'en': 'x'},
          'day': '15',
          'year': '1447',
        },
        'gregorian': {'date': '01-06-2026'},
      },
    };
    final london = PrayerTimesModel.fromJson(answer('+01:00'));
    expect(london.timings[PrayerName.fajr], '02:40');
    expect(london.timings[PrayerName.isha], '00:15');
    expect(london.at(PrayerName.isha), DateTime(2026, 6, 2, 0, 15));
    expect(london.utcOffset, 60);
    expect(PrayerTimesModel.fromJson(answer('-03:30')).utcOffset, -210);
    expect(PrayerTimesModel.fromJson(answer('+00:00')).utcOffset, 0);
  });
}
