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

  test('a night without sunrise keeps Maghrib and Isha on their day', () {
    const polar = {
      PrayerName.fajr: '07:24',
      PrayerName.sunrise: '12:43',
      PrayerName.dhuhr: '12:43',
      PrayerName.asr: '13:10',
      PrayerName.maghrib: '12:43',
      PrayerName.isha: '17:49',
    };
    final rounded = {
      ...polar,
      PrayerName.sunrise: '12:44',
      PrayerName.maghrib: '12:42',
    };
    for (final (hour, minute, current, next, nextAt) in [
      (6, 0, PrayerName.isha, PrayerName.fajr, DateTime(2026, 12, 25, 7, 24)),
      (
        12,
        50,
        PrayerName.dhuhr,
        PrayerName.asr,
        DateTime(2026, 12, 25, 13, 10),
      ),
      (
        14,
        0,
        PrayerName.maghrib,
        PrayerName.isha,
        DateTime(2026, 12, 25, 17, 49),
      ),
      (20, 0, PrayerName.isha, PrayerName.fajr, DateTime(2026, 12, 26, 7, 24)),
    ]) {
      for (final timings in [polar, rounded]) {
        final moment = _at(hour, minute, timings: timings);
        expect(moment.current, current, reason: '$hour:$minute');
        expect((moment.next, moment.nextAt), (next, nextAt));
        expect(moment.dayFraction, inInclusiveRange(0, 1));
      }
    }
  });

  test('the dot of a night without sunrise stands before Asr at 12:50', () {
    final moment = _at(
      12,
      50,
      timings: const {
        PrayerName.fajr: '07:24',
        PrayerName.sunrise: '12:43',
        PrayerName.dhuhr: '12:43',
        PrayerName.asr: '13:10',
        PrayerName.maghrib: '12:43',
        PrayerName.isha: '17:49',
      },
    );
    expect(moment.current, PrayerName.dhuhr);
    expect(moment.dayFraction, inInclusiveRange(2.5 / 6, 3.5 / 6));
  });

  test('a day whose sun rises and sets after midnight stays in order', () {
    const summer = {
      PrayerName.fajr: '02:10',
      PrayerName.sunrise: '00:44',
      PrayerName.dhuhr: '12:48',
      PrayerName.asr: '17:30',
      PrayerName.maghrib: '00:43',
      PrayerName.isha: '00:50',
    };
    final noon = _at(13, 0, timings: summer);
    expect((noon.current, noon.next), (PrayerName.dhuhr, PrayerName.asr));
    final evening = _at(18, 0, timings: summer);
    expect(evening.nextAt, DateTime(2026, 12, 26, 0, 43));
  });

  test('a Fajr before midnight belongs to the day after it', () {
    final early = {..._today, PrayerName.fajr: '23:50'};
    final noon = _at(12, 0, timings: early);
    expect((noon.current, noon.next), (PrayerName.dhuhr, PrayerName.asr));
    expect(_at(23, 55, timings: early).current, PrayerName.fajr);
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
