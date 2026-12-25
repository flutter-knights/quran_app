import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';

class PrayerTimes {
  final String key;
  final Map<PrayerName, String> timings;
  final Date date;
  final int? utcOffset;

  const PrayerTimes({
    required this.key,
    required this.timings,
    required this.date,
    this.utcOffset,
  });

  DateTime? get day {
    final parts = key.split('-').map(int.tryParse).toList();
    return parts.length == 3 && !parts.contains(null)
        ? DateTime(parts[2]!, parts[1]!, parts[0]!)
        : null;
  }

  DateTime? at(PrayerName prayer) {
    final day = this.day;
    if (day == null) return null;
    final all = prayersOn(day, timings);
    return all == null
        ? prayerTimeOn(day, timings[prayer])
        : all.where((time) => time.prayer == prayer).firstOrNull?.at;
  }
}

class Date {
  final String month;
  final String weekDay;
  final String year;
  final String day;
  final String enMonth;
  final String enWeekDay;
  final String gregorianDate;

  Date({
    required this.month,
    required this.weekDay,
    required this.day,
    required this.year,
    required this.enMonth,
    required this.enWeekDay,
    required this.gregorianDate,
  });
}
