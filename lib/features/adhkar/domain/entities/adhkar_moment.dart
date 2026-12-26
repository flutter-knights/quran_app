import 'package:equatable/equatable.dart';

import '../../../../core/constants/prayer_name.dart';
import '../../../../core/prayer/prayer_moment.dart';
import 'adhkar_category.dart';

class AdhkarMoment extends Equatable {
  AdhkarMoment.of(PrayerMoment moment)
    : prayer = moment.last,
      lastPrayerAt = moment.lastAt,
      nextPrayer = moment.next,
      nextPrayerAt = moment.nextAt,
      isAfterPrayer =
          moment.now.difference(moment.lastAt) < const Duration(hours: 1);

  final PrayerName prayer;
  final DateTime lastPrayerAt;
  final PrayerName nextPrayer;
  final DateTime nextPrayerAt;
  final bool isAfterPrayer;

  AdhkarCategoryId? get currentSet => switch (prayer) {
    PrayerName.fajr || PrayerName.sunrise => AdhkarCategoryId.morning,
    PrayerName.dhuhr => null,
    PrayerName.asr || PrayerName.maghrib => AdhkarCategoryId.evening,
    PrayerName.isha => AdhkarCategoryId.sleep,
  };

  List<AdhkarCategoryId> get dueNow => [
    if (isAfterPrayer) AdhkarCategoryId.afterPrayer,
    ?currentSet,
  ];

  @override
  List<Object?> get props => [
    prayer,
    lastPrayerAt,
    nextPrayerAt,
    isAfterPrayer,
  ];
}
