import 'package:equatable/equatable.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/errors/failure.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';

enum StaleCause { place, method }

class PrayerDay extends Equatable {
  const PrayerDay({
    required this.location,
    required this.today,
    this.tomorrow,
    this.staleCause,
    this.timesPlace,
    this.failure,
  });

  final Location location;
  final PrayerTimes today;
  final PrayerTimes? tomorrow;
  final StaleCause? staleCause;
  final PlaceName? timesPlace;
  final Failure? failure;

  bool get isStale => staleCause != null;

  bool get isOnAnotherClock {
    final city = today.utcOffset;
    final phone = today.at(PrayerName.dhuhr)?.timeZoneOffset.inMinutes;
    return location.byHand && !isStale && city != null && city != phone;
  }

  @override
  List<Object?> get props => [
    location,
    today,
    tomorrow,
    staleCause,
    timesPlace,
    failure,
  ];
}
