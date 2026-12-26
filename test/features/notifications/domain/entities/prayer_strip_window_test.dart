import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_cell.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_state.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_window.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_render_style.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_style.dart';

void main() {
  const day = PrayerStripState(
    cells: [PrayerCell(label: 'Fajr', timeFormatted: '5:15', minutes: 315)],
    dateKey: '25-12-2026',
    hijriDateLabel: '16 Rajab',
    weekdayLabel: 'Friday',
    localeCode: 'en',
  );

  test('toJson carries the days, the look and the words once', () {
    const window = PrayerStripWindow(
      days: [day, day],
      style: StripRenderStyle(
        expanded: true,
        countdown: false,
        look: StripLook.dark,
      ),
      nextTag: 'Next',
      tomorrowTag: 'tomorrow',
      currentTag: 'current prayer',
    );
    expect(window.toJson(), {
      'days': [day.toJson(), day.toJson()],
      'style': {'expanded': true, 'countdown': false, 'look': 'dark'},
      'nextTag': 'Next',
      'tomorrowTag': 'tomorrow',
      'currentTag': 'current prayer',
    });
    expect(window, isNot(const PrayerStripWindow(days: [day, day])));
  });

  test('toJson omits the style when unset', () {
    const window = PrayerStripWindow(days: [day]);
    expect(window.toJson().containsKey('style'), isFalse);
  });
}
