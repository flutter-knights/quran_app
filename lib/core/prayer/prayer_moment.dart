import 'package:equatable/equatable.dart';
import 'package:quran_app/core/constants/prayer_name.dart';

typedef PrayerTime = ({PrayerName prayer, DateTime at});

DateTime? prayerTimeOn(DateTime day, String? time) {
  final parts = time?.split(':') ?? const [];
  if (parts.length < 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1].split(' ').first);
  if (hour == null || minute == null) return null;
  return DateTime(day.year, day.month, day.day, hour, minute);
}

const _acrossMidnight = Duration(hours: 6);

List<PrayerTime>? prayersOn(DateTime day, Map<PrayerName, String> timings) {
  final noon = prayerTimeOn(day, timings[PrayerName.dhuhr]);
  if (noon == null) return null;
  final result = <PrayerTime>[];
  for (final prayer in PrayerName.values) {
    final at = prayerTimeOn(day, timings[prayer]);
    if (at == null) {
      if (prayer == PrayerName.sunrise) continue;
      return null;
    }
    final shift = switch (prayer) {
      PrayerName.fajr ||
      PrayerName.sunrise when at.difference(noon) > _acrossMidnight => -1,
      PrayerName.maghrib ||
      PrayerName.isha when noon.difference(at) > _acrossMidnight => 1,
      _ => 0,
    };
    result.add((
      prayer: prayer,
      at: DateTime(at.year, at.month, at.day + shift, at.hour, at.minute),
    ));
  }
  return result;
}

class PrayerMoment extends Equatable {
  const PrayerMoment._({
    required this.now,
    required PrayerTime period,
    required PrayerTime last,
    required PrayerTime next,
    required PrayerTime following,
    required this.dayFraction,
  }) : _period = period,
       _last = last,
       _next = next,
       _following = following;

  final DateTime now;
  final PrayerTime _period;
  final PrayerTime _last;
  final PrayerTime _next;
  final PrayerTime _following;
  final double dayFraction;

  PrayerName? get current =>
      _period.prayer == PrayerName.sunrise ? null : _period.prayer;

  PrayerName get lead => current ?? next;

  PrayerName get last => _last.prayer;
  DateTime get lastAt => _last.at;

  PrayerName get next => _next.prayer;
  DateTime get nextAt => _next.at;
  Duration get remaining => nextAt.difference(now);
  bool get nextIsTomorrow => next == PrayerName.fajr && nextAt.day != now.day;

  DateTime? get endsAt =>
      _following.prayer == PrayerName.sunrise ? _following.at : null;

  bool get justBegan =>
      current != null &&
      now.difference(_period.at) < const Duration(minutes: 1);

  DateTime get changesAt => _following.at;
  Duration get untilChange => changesAt.difference(now);

  PrayerName get from => _period.prayer;
  PrayerName get to => _following.prayer;

  double get progress =>
      now.difference(_period.at).inSeconds /
      _following.at.difference(_period.at).inSeconds;

  @override
  List<Object?> get props => [now, _period, _last, _next, _following];

  static PrayerMoment? at(
    DateTime now,
    Map<PrayerName, String> today, {
    Map<PrayerName, String>? tomorrow,
  }) {
    final midnight = DateTime(now.year, now.month, now.day);
    DateTime day(int offset) =>
        DateTime(midnight.year, midnight.month, midnight.day + offset);
    final times = prayersOn(midnight, today);
    if (times == null) return null;
    final all = [
      ...prayersOn(day(-1), today)!,
      ...times,
      ...?prayersOn(day(1), tomorrow ?? today) ?? prayersOn(day(1), today),
    ];
    final ahead = all.indexWhere((t) => t.at.isAfter(now));
    final period = all[ahead - 1];
    return PrayerMoment._(
      now: now,
      period: period,
      last: all.take(ahead).lastWhere((t) => t.prayer != PrayerName.sunrise),
      next: all.skip(ahead).firstWhere((t) => t.prayer != PrayerName.sunrise),
      following: all[ahead],
      dayFraction: _fraction(now, midnight, day(1), times),
    );
  }

  static double _fraction(
    DateTime now,
    DateTime start,
    DateTime end,
    List<PrayerTime> times,
  ) {
    final stops = [
      (at: start, place: 0.0),
      for (final t in times)
        if (t.at.isBefore(end))
          (at: t.at, place: (t.prayer.index + .5) / PrayerName.values.length),
      (at: end, place: 1.0),
    ];
    final i = stops.lastIndexWhere((s) => !s.at.isAfter(now));
    final (from, to) = (stops[i], stops[i + 1]);
    return from.place +
        (to.place - from.place) *
            now.difference(from.at).inSeconds /
            to.at.difference(from.at).inSeconds;
  }
}
