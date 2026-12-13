import 'package:hive_ce/hive.dart';
import 'package:quran_app/core/errors/exceptions.dart';
import 'package:quran_app/core/localization/pending_s.dart';
import 'package:quran_app/features/home/data/models/location_hive_model.dart';
import 'package:quran_app/features/home/domain/entities/location.dart';

class LocationLocalDataSource {
  Box<LocationHiveModel> locationHiveBox;
  LocationLocalDataSource({required this.locationHiveBox});

  Future<void> cache(Location location) async {
    try {
      await locationHiveBox.put('userLocation', location.toHive());
    } catch (_) {
      throw CacheException(PendingS.current.failure_cache);
    }
  }

  Location? getCached() {
    final locationHiveModel = locationHiveBox.get('userLocation');
    if (locationHiveModel == null) return null;
    return locationHiveModel.toEntity();
  }
}
