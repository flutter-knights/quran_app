import 'dart:convert';
import 'dart:io';

import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_moment.dart';
import 'package:quran_app/features/adhkar/data/models/adhkar_category_model.dart';
import 'package:quran_app/features/adhkar/domain/entities/adhkar_category.dart';
import 'package:quran_app/features/adhkar/domain/entities/dhikr.dart';
import 'package:quran_app/features/home/domain/entities/prayer_times.dart';

final allAdhkar = [
  for (final category
      in (jsonDecode(File('assets/json/adhkar.json').readAsStringSync())
              as Map<String, dynamic>)['categories']
          as List)
    AdhkarCategoryModel.fromJson(category as Map<String, dynamic>),
];

AdhkarCategory adhkarCategory(AdhkarCategoryId id) =>
    allAdhkar.singleWhere((category) => category.id == id);

Dhikr dhikr(String id) => allAdhkar
    .expand((category) => category.items)
    .singleWhere((dhikr) => dhikr.id == id);

final cairoTimes = PrayerTimes(
  key: '24-12-2026',
  timings: const {
    PrayerName.fajr: '05:13',
    PrayerName.sunrise: '06:46',
    PrayerName.dhuhr: '11:52',
    PrayerName.asr: '14:55',
    PrayerName.maghrib: '17:01',
    PrayerName.isha: '18:45',
  },
  date: Date(
    month: 'رجب',
    weekDay: 'الخميس',
    day: '15',
    year: '1448',
    enMonth: 'Rajab',
    enWeekDay: 'Thursday',
    gregorianDate: '24-12-2026',
  ),
);

PrayerMoment momentAt(DateTime now) =>
    PrayerMoment.at(now, cairoTimes.timings)!;
