import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/notifications/domain/builders/prayer_strip_state_builder.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_state.dart';

const _timings = {
  PrayerName.fajr: '05:15',
  PrayerName.sunrise: '06:48',
  PrayerName.dhuhr: '11:55',
  PrayerName.asr: '14:43',
  PrayerName.maghrib: '17:02',
  PrayerName.isha: '18:25',
};

void main() {
  PrayerStripState? build(
    String localeCode, {
    Map<PrayerName, String> timings = _timings,
    bool use24Hour = false,
    DateTime? day,
  }) => PrayerStripStateBuilder.build(
    prayerTimes: PrayerTimes(
      key: '25-12-2026',
      timings: timings,
      date: Date(
        month: 'رَجَب',
        weekDay: 'الجمعة',
        day: '16',
        year: '1448',
        enMonth: 'Rajab',
        enWeekDay: "Al Juma'a",
        gregorianDate: '25-12-2026',
      ),
    ),
    day: day ?? DateTime(2026, 12, 25),
    localeCode: localeCode,
    use24Hour: use24Hour,
    nextInLabel: (prayer) => '$prayer…',
  );

  test('five prayers from Fajr to Isha, with sunrise beside them', () {
    final s = build('en')!;
    expect(
      [for (final c in s.cells) (c.label, c.minutes)],
      [
        ('Fajr', 315),
        ('Jumu’ah', 715),
        ('Asr', 883),
        ('Maghrib', 1022),
        ('Isha', 1105),
      ],
    );
    expect(s.sunriseMinutes, 408);
    expect(s.dateKey, '25-12-2026');
    expect(s.cells[2].nextLabel, 'Asr…');
  });

  test('times read as in the design, with the marker kept apart', () {
    final ar = build('ar')!;
    expect(
      [for (final c in ar.cells) c.timeFormatted],
      ['٥:١٥', '١١:٥٥', '٢:٤٣', '٥:٠٢', '٦:٢٥'],
    );
    expect(ar.cells[0].timeFull, '٥:١٥ ص');
    expect(ar.cells[2].timeFull, '٢:٤٣ م');
    expect(build('en')!.cells[1].timeFull, '11:55 AM');
  });

  test('a 24-hour clock has no marker', () {
    final s = build('ar', use24Hour: true)!;
    expect(s.cells[0].timeFormatted, '٠٥:١٥');
    expect(s.cells[2].timeFull, '١٤:٤٣');
  });

  test('the day is named in the language of the app', () {
    final ar = build('ar')!;
    expect((ar.weekdayLabel, ar.hijriDateLabel), ('الجمعة', '١٦ رجب'));
    final en = build('en')!;
    expect((en.weekdayLabel, en.hijriDateLabel), ('Friday', '16 Rajab'));
    final sunday = build('ar', day: DateTime(2026, 12, 27))!;
    expect((sunday.weekdayLabel, sunday.cells[1].label), ('الأحد', 'الظهر'));
  });

  test('Isha after midnight keeps its own clock time', () {
    final s = build('en', timings: {..._timings, PrayerName.isha: '00:15'})!;
    expect((s.cells[4].minutes, s.cells[4].timeFull), (15, '12:15 AM'));
  });

  test('a day with a missing or broken prayer is not built', () {
    expect(build('ar', timings: {..._timings}..remove(PrayerName.asr)), isNull);
    expect(build('ar', timings: {..._timings, PrayerName.isha: '-'}), isNull);
    expect(
      build(
        'ar',
        timings: {..._timings}..remove(PrayerName.sunrise),
      )!.sunriseMinutes,
      isNull,
    );
  });
}
