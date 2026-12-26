import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/localization/day_wording.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_cell.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_strip_state.dart';

class PrayerStripStateBuilder {
  const PrayerStripStateBuilder._();

  static const _arabicWeekdays = [
    'الاثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
    'الأحد',
  ];

  static const _englishWeekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static PrayerStripState? build({
    required PrayerTimes prayerTimes,
    required DateTime day,
    required String localeCode,
    required bool use24Hour,
    String Function(String prayerLabel)? nextInLabel,
  }) {
    final times = prayersOn(day, prayerTimes.timings);
    if (times == null) return null;
    final arabic = localeCode == 'ar';
    final wording = PrayerWording(arabic: arabic, use24Hour: use24Hour);
    final words = DayWording(localeCode);
    final date = prayerTimes.date;
    int? sunrise;
    final cells = <PrayerCell>[];
    for (final (:prayer, :at) in times) {
      final minutes = at.hour * 60 + at.minute;
      if (prayer == PrayerName.sunrise) {
        sunrise = minutes;
        continue;
      }
      final label = wording.nameOn(prayer, day);
      cells.add(
        PrayerCell(
          label: label,
          timeFormatted: wording.clock(at),
          timeFull: wording.time(at),
          minutes: minutes,
          nextLabel: nextInLabel?.call(label) ?? '',
        ),
      );
    }
    return PrayerStripState(
      cells: cells,
      sunriseMinutes: sunrise,
      dateKey: date.gregorianDate,
      hijriDateLabel:
          '${words.digits(int.tryParse(date.day) ?? date.day)} '
          '${words.hijriMonth(ar: date.month, en: date.enMonth)}',
      weekdayLabel: (arabic
          ? _arabicWeekdays
          : _englishWeekdays)[day.weekday - 1],
      localeCode: localeCode,
    );
  }
}
