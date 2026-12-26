import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/core/prayer/prayer_wording.dart';

String prayerNameLabel(
  PrayerName prayer, {
  required bool arabic,
  bool friday = false,
}) => PrayerWording(arabic: arabic).name(prayer, friday: friday);
