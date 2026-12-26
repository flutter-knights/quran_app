import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_cell.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_state.dart';

void main() {
  PrayerStripState state({int? sunrise}) => PrayerStripState(
    cells: const [
      PrayerCell(
        label: 'Fajr',
        timeFormatted: '5:15',
        timeFull: '5:15 AM',
        minutes: 315,
        nextLabel: 'Fajr in',
      ),
    ],
    sunriseMinutes: sunrise,
    dateKey: '25-12-2026',
    hijriDateLabel: '16 Rajab',
    weekdayLabel: 'Friday',
    localeCode: 'en',
  );

  test('toJson carries what the native strip reads', () {
    expect(state(sunrise: 408).toJson(), {
      'cells': [
        {
          'label': 'Fajr',
          'time': '5:15',
          'timeFull': '5:15 AM',
          'minutes': 315,
          'nextLabel': 'Fajr in',
        },
      ],
      'sunriseMinutes': 408,
      'dateKey': '25-12-2026',
      'hijriDateLabel': '16 Rajab',
      'weekdayLabel': 'Friday',
      'localeCode': 'en',
    });
  });

  test('a day without sunrise leaves the key out', () {
    expect(state().toJson().containsKey('sunriseMinutes'), isFalse);
    expect(state(), isNot(state(sunrise: 408)));
  });
}
