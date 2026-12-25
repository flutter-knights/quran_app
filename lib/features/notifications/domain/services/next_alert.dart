import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/features/notifications/domain/entities/prayer_alert.dart';

typedef NextAlert = ({PrayerName prayer, DateTime at, PrayerAlert alert});

NextAlert? nextAlert({
  required DateTime now,
  required Map<PrayerName, String> today,
  Map<PrayerName, String>? tomorrow,
  required Map<PrayerName, PrayerAlert> alerts,
}) {
  final times = [
    ...?prayersOn(DateTime(now.year, now.month, now.day - 1), today),
    ...?prayersOn(DateTime(now.year, now.month, now.day), today),
    ...?prayersOn(
      DateTime(now.year, now.month, now.day + 1),
      tomorrow ?? today,
    ),
  ];
  for (final (:prayer, :at) in times) {
    final alert = alerts[prayer];
    if (alert != null && alert.enabled && at.isAfter(now)) {
      return (prayer: prayer, at: at, alert: alert);
    }
  }
  return null;
}
