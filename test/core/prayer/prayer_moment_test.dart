import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';

const _today = {
  PrayerName.fajr: '05:15',
  PrayerName.sunrise: '06:48',
  PrayerName.dhuhr: '11:55',
  PrayerName.asr: '14:43',
  PrayerName.maghrib: '17:02',
  PrayerName.isha: '18:25',
};

PrayerMoment _at(
  int hour,
  int minute, {
  int day = 25,
  Map<PrayerName, String> timings = _today,
  Map<PrayerName, String>? tomorrow,
}) => PrayerMoment.at(
  DateTime(2026, 12, day, hour, minute),
  timings,
  tomorrow: tomorrow,
)!;

void main() {
  test('a prayer is current from its time to the next', () {
    for (final (hour, minute, current, next) in [
      (5, 15, PrayerName.fajr, PrayerName.dhuhr),
      (6, 47, PrayerName.fajr, PrayerName.dhuhr),
      (11, 55, PrayerName.dhuhr, PrayerName.asr),
      (14, 42, PrayerName.dhuhr, PrayerName.asr),
      (14, 43, PrayerName.asr, PrayerName.maghrib),
      (17, 2, PrayerName.maghrib, PrayerName.isha),
      (18, 25, PrayerName.isha, PrayerName.fajr),
      (23, 59, PrayerName.isha, PrayerName.fajr),
    ]) {
      final moment = _at(hour, minute);
      expect(moment.current, current, reason: '$hour:$minute');
      expect(moment.next, next, reason: '$hour:$minute');
    }
  });

  test('Fajr ends at sunrise and only Fajr has an end of its own', () {
    expect(_at(5, 30).endsAt, DateTime(2026, 12, 25, 6, 48));
    expect(_at(12, 0).endsAt, isNull);
  });

  test('nothing is current from sunrise to Dhuhr and Dhuhr leads', () {
    for (final (hour, minute) in [(6, 48), (9, 10), (11, 54)]) {
      final moment = _at(hour, minute);
      expect(moment.current, isNull);
      expect(moment.lead, PrayerName.dhuhr);
      expect(moment.next, PrayerName.dhuhr);
      expect(moment.nextAt, DateTime(2026, 12, 25, 11, 55));
      expect(moment.last, PrayerName.fajr);
      expect(moment.lastAt, DateTime(2026, 12, 25, 5, 15));
    }
  });

  test('after Isha the next is tomorrow, from tomorrow\'s own times', () {
    final known = _at(20, 0, tomorrow: {..._today, PrayerName.fajr: '05:16'});
    expect(known.nextAt, DateTime(2026, 12, 26, 5, 16));
    expect(known.nextIsTomorrow, isTrue);
    expect(_at(20, 0).nextAt, DateTime(2026, 12, 26, 5, 15));
  });

  test('from midnight to Fajr the name stays Isha', () {
    final moment = _at(2, 15);
    expect(moment.current, PrayerName.isha);
    expect(moment.lead, PrayerName.isha);
    expect(moment.lastAt, DateTime(2026, 12, 24, 18, 25));
    expect(moment.next, PrayerName.fajr);
    expect(moment.nextAt, DateTime(2026, 12, 25, 5, 15));
    expect(moment.nextIsTomorrow, isFalse);
  });

  test('an Isha after midnight belongs to the evening before', () {
    const north = {
      PrayerName.fajr: '02:40',
      PrayerName.sunrise: '04:30',
      PrayerName.dhuhr: '13:10',
      PrayerName.asr: '17:30',
      PrayerName.maghrib: '21:50',
      PrayerName.isha: '00:20',
    };
    final evening = _at(23, 0, timings: north);
    expect(evening.current, PrayerName.maghrib);
    expect(evening.next, PrayerName.isha);
    expect(evening.nextAt, DateTime(2026, 12, 26, 0, 20));
    final late = _at(0, 10, timings: north);
    expect(late.current, PrayerName.maghrib);
    expect(late.nextAt, DateTime(2026, 12, 25, 0, 20));
    expect(_at(1, 0, timings: north).current, PrayerName.isha);
  });

  test('the dot moves along the six teeth of the day', () {
    expect(_at(0, 0).dayFraction, 0);
    expect(_at(5, 15).dayFraction, closeTo(.5 / 6, 1e-9));
    expect(_at(6, 48).dayFraction, closeTo(1.5 / 6, 1e-9));
    expect(_at(18, 25).dayFraction, closeTo(5.5 / 6, 1e-9));
    var previous = -1.0;
    for (var minute = 0; minute < 24 * 60; minute++) {
      final fraction = _at(minute ~/ 60, minute % 60).dayFraction;
      expect(fraction, greaterThan(previous));
      expect(fraction, inInclusiveRange(0, 1));
      previous = fraction;
    }
  });

  test('the way through the present time is a fraction', () {
    expect(_at(11, 55).progress, 0);
    expect(_at(13, 19).progress, closeTo(.5, .01));
    expect(_at(6, 1).progress, closeTo(.49, .01));
    expect(
      (_at(6, 1).from, _at(6, 1).to),
      (PrayerName.fajr, PrayerName.sunrise),
    );
    expect(
      (_at(9, 0).from, _at(9, 0).to),
      (PrayerName.sunrise, PrayerName.dhuhr),
    );
    expect(
      (_at(23, 0).from, _at(23, 0).to),
      (PrayerName.isha, PrayerName.fajr),
    );
  });

  test('missing or broken times give nothing', () {
    final now = DateTime(2026, 12, 25, 12);
    expect(PrayerMoment.at(now, const {}), isNull);
    expect(PrayerMoment.at(now, {..._today, PrayerName.asr: 'x'}), isNull);
  });
}
