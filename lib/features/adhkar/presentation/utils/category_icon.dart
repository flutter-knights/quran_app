import 'package:hugeicons/hugeicons.dart';

import '../../domain/entities/adhkar_category.dart';

List<List<dynamic>> categoryIcon(AdhkarCategoryId id) => switch (id) {
  AdhkarCategoryId.morning => HugeIcons.strokeRoundedSun01,
  AdhkarCategoryId.evening => HugeIcons.strokeRoundedSunset,
  AdhkarCategoryId.afterPrayer => HugeIcons.strokeRoundedSalah,
  AdhkarCategoryId.sleep => HugeIcons.strokeRoundedMoon02,
  AdhkarCategoryId.waking => HugeIcons.strokeRoundedSunrise,
  AdhkarCategoryId.tasbih => HugeIcons.strokeRoundedTasbih,
  AdhkarCategoryId.travel => HugeIcons.strokeRoundedAirplane01,
  AdhkarCategoryId.home => HugeIcons.strokeRoundedHome01,
  AdhkarCategoryId.mosque => HugeIcons.strokeRoundedMosque01,
  AdhkarCategoryId.prayer => HugeIcons.strokeRoundedPrayerRug01,
  AdhkarCategoryId.distress => HugeIcons.strokeRoundedUmbrella,
  AdhkarCategoryId.illness => HugeIcons.strokeRoundedStethoscope,
  AdhkarCategoryId.night => HugeIcons.strokeRoundedMoonStar,
  AdhkarCategoryId.nature => HugeIcons.strokeRoundedCloudAngledRain,
  AdhkarCategoryId.comprehensive => HugeIcons.strokeRoundedDua,
  AdhkarCategoryId.quranDuas => HugeIcons.strokeRoundedQuran01,
};
