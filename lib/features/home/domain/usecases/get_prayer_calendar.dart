import 'package:quran_app/features/home/domain/entities/prayer_times.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';

class GetPrayerCalendar {
  GetPrayerCalendar({required this.prayerTimesRepository});

  final PrayerTimesRepository prayerTimesRepository;

  List<PrayerTimes> call() => [
    for (final day in prayerTimesRepository.cachedDays())
      if (day.day != null) day,
  ];
}
