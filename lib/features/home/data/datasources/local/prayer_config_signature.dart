import 'package:hive_ce/hive.dart';

/// Builds a stable string describing every input that determines prayer times.
/// Coordinates are rounded to 1 decimal place (~11 km) so ordinary commuting
/// jitter does not trigger a full-month refetch (prayer-time deltas at that
/// scale are seconds), while genuine relocations do.
String buildPrayerConfigSignature({
  required double latitude,
  required double longitude,
  required int method,
  required int school,
}) {
  final lat = latitude.toStringAsFixed(1);
  final lon = longitude.toStringAsFixed(1);
  return '${lat}_${lon}_${method}_$school';
}

class PrayerConfigSignatureStore {
  PrayerConfigSignatureStore({required this.box});
  final Box box;
  static const _key = 'prayer_config_signature';

  String? get stored => box.get(_key) as String?;

  Future<void> store(String signature) => box.put(_key, signature);
}
