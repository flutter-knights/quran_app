import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';

const cairo = Location(
  latitude: 30.0626,
  longitude: 31.2497,
  city: 'القاهرة',
  enCity: 'Cairo',
  country: 'مصر',
  enCountry: 'Egypt',
);

const makkah = Location(
  latitude: 21.4225,
  longitude: 39.8262,
  city: 'مكة المكرمة',
  enCity: 'Makkah',
  country: 'السعودية',
  enCountry: 'Saudi Arabia',
);

const fridayTimings = {
  PrayerName.fajr: '05:15',
  PrayerName.sunrise: '06:48',
  PrayerName.dhuhr: '11:55',
  PrayerName.asr: '14:43',
  PrayerName.maghrib: '17:02',
  PrayerName.isha: '18:25',
};

PrayerTimes prayerDayOf(
  String key, {
  Map<PrayerName, String> timings = fridayTimings,
  String day = '15',
  int? utcOffset,
}) => PrayerTimes(
  key: key,
  utcOffset: utcOffset,
  timings: timings,
  date: Date(
    month: 'جُمادى الآخرة',
    weekDay: 'الجمعة',
    day: day,
    year: '1448',
    enMonth: 'Jumādá al-ākhirah',
    enWeekDay: 'Al Juma\'a',
    gregorianDate: key,
  ),
);

final friday = prayerDayOf('25-12-2026');
final saturday = prayerDayOf(
  '26-12-2026',
  timings: {...fridayTimings, PrayerName.fajr: '05:16'},
  day: '16',
);
