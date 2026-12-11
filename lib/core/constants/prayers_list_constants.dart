import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/core/constants/prayer_name.dart';
import 'package:quran_app/generated/l10n.dart';

export 'package:quran_app/core/constants/prayer_name.dart';

class PrayerData<T1, T2> {
  final T1 prayerName;
  final T2 prayerIcon;

  PrayerData({required this.prayerName, required this.prayerIcon});
}

const prayersList = [
  PrayerName.fajr,
  PrayerName.sunrise,
  PrayerName.dhuhr,
  PrayerName.asr,
  PrayerName.maghrib,
  PrayerName.isha,
];

Map<PrayerName, PrayerData> prayersMap(S s) => {
  PrayerName.fajr: PrayerData(
    prayerName: s.fajr,
    prayerIcon: AssetsDir.iconsDir('icon_dawn.svg'),
  ),
  PrayerName.sunrise: PrayerData(
    prayerName: s.sunrise,
    prayerIcon: AssetsDir.iconsDir('icon_sunrise.svg'),
  ),

  PrayerName.dhuhr: PrayerData(
    prayerName: s.dhuhr,
    prayerIcon: AssetsDir.iconsDir('icon_sun.svg'),
  ),
  PrayerName.asr: PrayerData(
    prayerName: s.asr,
    prayerIcon: AssetsDir.iconsDir('icon_sun_descent.svg'),
  ),
  PrayerName.maghrib: PrayerData(
    prayerName: s.maghrib,
    prayerIcon: AssetsDir.iconsDir('icon_sunset.svg'),
  ),
  PrayerName.isha: PrayerData(
    prayerName: s.isha,
    prayerIcon: AssetsDir.iconsDir('icon_night.svg'),
  ),
};
