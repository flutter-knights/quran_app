import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';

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
  static const _placeKey = 'prayer_config_place';

  String? get stored => box.get(_key) as String?;

  PlaceName? get place => switch (box.get(_placeKey)) {
    [final String ar, final String en] => (
      ar: ar.isEmpty ? null : ar,
      en: en.isEmpty ? null : en,
    ),
    _ => null,
  };

  Future<void> store(String signature, {PlaceName? place}) => box.putAll({
    _key: signature,
    _placeKey: place == null ? null : [place.ar ?? '', place.en ?? ''],
  });
}
