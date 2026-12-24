import 'package:equatable/equatable.dart';

import '../../../../core/constants/prayer_name.dart';
import 'adhkar_category.dart';

class AdhkarMoment extends Equatable {
  const AdhkarMoment({
    required this.prayer,
    required this.lastPrayerAt,
    required this.isAfterPrayer,
    required this.timings,
  });

  final PrayerName prayer;
  final DateTime lastPrayerAt;
  final bool isAfterPrayer;
  final Map<PrayerName, String> timings;

  static AdhkarMoment? at(DateTime now, Map<PrayerName, String> timings) {
    final times = <PrayerName, DateTime>{};
    for (final prayer in PrayerName.values) {
      if (prayer == PrayerName.sunrise) continue;
      final time = _timeOn(now, timings[prayer]);
      if (time == null) return null;
      times[prayer] = time;
    }
    final passed = [
      for (final entry in times.entries)
        if (!entry.value.isAfter(now)) entry,
    ]..sort((a, b) => a.value.compareTo(b.value));
    final isha = times[PrayerName.isha]!;
    final last = passed.isEmpty
        ? MapEntry(
            PrayerName.isha,
            DateTime(
              isha.year,
              isha.month,
              isha.day - 1,
              isha.hour,
              isha.minute,
            ),
          )
        : passed.last;
    return AdhkarMoment(
      prayer: last.key,
      lastPrayerAt: last.value,
      isAfterPrayer: now.difference(last.value) < const Duration(hours: 1),
      timings: timings,
    );
  }

  static DateTime? _timeOn(DateTime day, String? time) {
    final parts = time?.split(':') ?? const [];
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  AdhkarCategoryId? get currentSet => switch (prayer) {
    PrayerName.fajr || PrayerName.sunrise => AdhkarCategoryId.morning,
    PrayerName.dhuhr => null,
    PrayerName.asr || PrayerName.maghrib => AdhkarCategoryId.evening,
    PrayerName.isha => AdhkarCategoryId.sleep,
  };

  @override
  List<Object?> get props => [prayer, lastPrayerAt, isAfterPrayer, timings];
}
