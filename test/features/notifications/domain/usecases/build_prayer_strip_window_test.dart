import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_render_style.dart';
import 'package:quran_app/features/notifications/domain/entities/strip_style.dart';
import 'package:quran_app/features/notifications/domain/usecases/build_prayer_strip_window.dart';

PrayerTimes _day(int day, {String isha = '18:25'}) => PrayerTimes(
  key: '$day-12-2026',
  timings: {
    PrayerName.fajr: '05:15',
    PrayerName.sunrise: '06:48',
    PrayerName.dhuhr: '11:55',
    PrayerName.asr: '14:43',
    PrayerName.maghrib: '17:02',
    PrayerName.isha: isha,
  },
  date: Date(
    month: 'رجب',
    weekDay: 'الجمعة',
    day: '${day - 9}',
    year: '1448',
    enMonth: 'Rajab',
    enWeekDay: 'Friday',
    gregorianDate: '$day-12-2026',
  ),
);

void main() {
  final build = BuildPrayerStripWindow();
  final now = DateTime(2026, 12, 25, 21);

  BuildPrayerStripWindowParams params(
    List<PrayerTimes> cachedDays, {
    int days = 30,
  }) => BuildPrayerStripWindowParams(
    localeCode: 'en',
    use24Hour: false,
    now: now,
    days: days,
    cachedDays: cachedDays,
    nextInLabel: (prayer) => '$prayer in',
    nextTag: 'Next',
    tomorrowTag: 'tomorrow',
    currentTag: 'current prayer',
    style: const StripRenderStyle(
      expanded: false,
      countdown: true,
      look: StripLook.light,
    ),
  );

  test('sends today and the days after it, each with its own names', () async {
    final window = await build(params([_day(25), _day(26), _day(27)], days: 2));
    expect(
      [for (final d in window!.days) (d.dateKey, d.weekdayLabel)],
      [('25-12-2026', 'Friday'), ('26-12-2026', 'Saturday')],
    );
    expect(
      [for (final d in window.days) d.cells[1].nextLabel],
      ['Jumu’ah in', 'Dhuhr in'],
    );
  });

  test('forwards the words and the look', () async {
    final window = (await build(params([_day(25)])))!;
    expect((window.nextTag, window.tomorrowTag), ('Next', 'tomorrow'));
    expect(window.currentTag, 'current prayer');
    expect(window.style!.look, StripLook.light);
  });

  test('stops at the first day that cannot be read', () async {
    final window = await build(
      params([_day(25), _day(26, isha: ''), _day(27)]),
    );
    expect(window!.days.length, 1);
    expect(await build(params([_day(25, isha: '')])), isNull);
    expect(await build(params(const [])), isNull);
  });
}
