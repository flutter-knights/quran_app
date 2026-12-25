part of 'prayer_calendar_cubit.dart';

class PrayerCalendarState extends Equatable {
  const PrayerCalendarState({
    this.days = const [],
    this.loading = false,
    this.failure,
  });

  final List<PrayerTimes> days;
  final bool loading;
  final Failure? failure;

  DateTime? get nextMonth {
    final last = days.lastOrNull?.day;
    return last == null ? null : DateTime(last.year, last.month + 1);
  }

  List<PrayerTimes> from(DateTime day) {
    final start = DateTime(day.year, day.month, day.day);
    final result = <PrayerTimes>[];
    for (final times in days) {
      final at = times.day!;
      if (at.isBefore(start)) continue;
      if (at != DateTime(start.year, start.month, start.day + result.length)) {
        break;
      }
      result.add(times);
    }
    return result;
  }

  @override
  List<Object?> get props => [days, loading, failure];
}
