import 'package:flutter_test/flutter_test.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';

const _timings = {
  PrayerName.fajr: '05:15',
  PrayerName.sunrise: '06:48',
  PrayerName.dhuhr: '11:55',
  PrayerName.asr: '14:43',
  PrayerName.maghrib: '17:02',
  PrayerName.isha: '18:25',
};

void main() {
  test('minutes before a prayer take the right form', () {
    const ar = PrayerWording(arabic: true);
    const en = PrayerWording(arabic: false);
    expect(ar.before(1), 'بدقيقة');
    expect(ar.before(2), 'بدقيقتين');
    expect(ar.before(5), 'بـ٥ دقائق');
    expect(ar.before(15), 'بـ١٥ دقيقة');
    expect((en.before(1), en.before(15)), ('1 minute', '15 minutes'));
  });

  const ar = PrayerWording(arabic: true);
  const en = PrayerWording(arabic: false);
  PrayerMoment at(int hour, int minute, [int second = 0]) =>
      PrayerMoment.at(DateTime(2026, 12, 25, hour, minute, second), _timings)!;

  test('a prayer is current', () {
    expect(ar.big(at(12, 20)), 'الجمعة');
    expect(ar.phrase(at(12, 20)), 'العصر ٢:٤٣ م، بعد ساعتين و٢٣ دقيقة');
    expect(ar.shortPhrase(at(12, 20)), 'العصر بعد ساعتين و٢٣ دقيقة');
    expect(
      ar.shortPhrase(at(12, 20), place: 'القاهرة'),
      'العصر في القاهرة بعد ساعتين و٢٣ دقيقة',
    );
    expect(ar.followUp(at(12, 20)), isNull);
    expect(en.big(at(12, 20)), 'Jumu’ah');
    expect(en.phrase(at(12, 20)), 'Asr 2:43 PM, in 2 h 23 min');
    expect(en.shortPhrase(at(12, 20)), 'Asr in 2 hours 23 minutes');
  });

  test('the minutes agree with the clock on the phone', () {
    expect(ar.phrase(at(12, 20, 40)), ar.phrase(at(12, 20)));
  });

  test('Fajr ends at sunrise, and the next prayer is named', () {
    expect(ar.big(at(5, 32)), 'الفجر');
    expect(ar.phrase(at(5, 32)), 'ينتهي وقت الفجر ٦:٤٨ ص، بعد ساعة و١٦ دقيقة');
    expect(ar.shortPhrase(at(5, 32)), ar.phrase(at(5, 32)));
    expect(ar.followUp(at(5, 32)), 'الصلاة التالية الجمعة ١١:٥٥ ص');
    expect(en.phrase(at(5, 32)), 'Fajr ends 6:48 AM, in 1 h 16 min');
    expect(en.followUp(at(5, 32)), 'Next prayer Jumu’ah 11:55 AM');
  });

  test('sunrise to Dhuhr leads with the next prayer', () {
    expect(ar.big(at(9, 10)), 'الجمعة');
    expect(
      ar.phrase(at(9, 10)),
      'يدخل وقت الجمعة ١١:٥٥ ص، بعد ساعتين و٤٥ دقيقة',
    );
    expect(en.phrase(at(9, 10)), 'Jumu’ah begins 11:55 AM, in 2 h 45 min');
  });

  test('after Isha, then after midnight', () {
    expect(ar.phrase(at(19, 10)), 'الفجر غدًا ٥:١٥ ص، بعد ١٠ ساعات و٥ دقائق');
    expect(ar.shortPhrase(at(19, 10)), 'الفجر بعد ١٠ ساعات و٥ دقائق');
    expect(en.phrase(at(19, 10)), 'Fajr tomorrow 5:15 AM, in 10 h 5 min');
    expect(ar.big(at(2, 15)), 'العشاء');
    expect(ar.phrase(at(2, 15)), 'الفجر ٥:١٥ ص، بعد ٣ ساعات');
    expect(ar.shortPhrase(at(2, 15)), 'الفجر ٥:١٥ ص، بعد ٣ ساعات');
  });

  test('the last ten minutes show seconds', () {
    expect(ar.after(const Duration(minutes: 10)), 'بعد ١٠ دقائق');
    expect(ar.after(const Duration(minutes: 9, seconds: 59)), 'بعد ٩:٥٩');
    expect(ar.after(const Duration(seconds: 7)), 'بعد ٠:٠٧');
    expect(en.after(const Duration(minutes: 9, seconds: 42)), 'in 9:42');
  });

  test('Arabic plurals after a preposition', () {
    String after(int minutes) => ar.span(Duration(minutes: minutes));
    expect(after(60), 'ساعة');
    expect(after(61), 'ساعة ودقيقة');
    expect(after(122), 'ساعتين ودقيقتين');
    expect(after(183), '٣ ساعات و٣ دقائق');
    expect(after(671), '١١ ساعة و١١ دقيقة');
  });

  test('24 hours has no marker', () {
    const day = PrayerWording(arabic: true, use24Hour: true);
    expect(day.time(DateTime(2026, 1, 1, 14, 3)), '١٤:٠٣');
    expect(ar.time(DateTime(2026, 1, 1, 0, 3)), '١٢:٠٣ ص');
    expect(en.time(DateTime(2026, 1, 1, 12, 3)), '12:03 PM');
  });

  test('Dhuhr is Jumu’ah on Friday only', () {
    final saturday = PrayerMoment.at(DateTime(2026, 12, 26, 12, 20), _timings)!;
    expect(ar.big(saturday), 'الظهر');
    expect(en.big(saturday), 'Dhuhr');
  });

  test('the first minute of a prayer says that its time has come', () {
    for (final phrase in [
      ar.phrase(at(14, 43)),
      ar.shortPhrase(at(14, 43, 59)),
    ]) {
      expect(phrase, 'حان وقت العصر');
    }
    expect(en.phrase(at(14, 43)), 'It is time for Asr');
    expect(ar.phrase(at(5, 15)), 'حان وقت الفجر');
    expect(ar.followUp(at(5, 15)), isNull);
    expect(ar.phrase(at(6, 48)), startsWith('يدخل وقت الجمعة'));
    expect(ar.phrase(at(14, 44)), 'المغرب ٥:٠٢ م، بعد ساعتين و١٨ دقيقة');
  });
}
