part of 'prayer_day_cubit.dart';

class PrayerDayState extends Equatable {
  const PrayerDayState({
    this.day,
    this.moment,
    this.failure,
    this.loading = false,
  });

  final PrayerDay? day;
  final PrayerMoment? moment;
  final Failure? failure;
  final bool loading;

  bool get waitsForConnection => day == null && failure is NetworkFailure;

  @override
  List<Object?> get props => [day, moment, failure, loading];
}
