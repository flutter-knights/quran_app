import 'package:hive_ce_flutter/adapters.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';
import 'package:quran_app/features/bookmarks/data/models/place_record_model.dart';
import 'package:quran_app/features/home/data/models/location_hive_model.dart';
import 'package:quran_app/features/home/data/models/prayer_times_hive_model.dart';
import 'package:quran_app/features/surah/data/models/last_read_hive_model.dart';

Future<void> initHive() async {
  await Hive.initFlutter();

  _register(PrayerTimesHiveModelAdapter());
  await Hive.openBox<PrayerTimesHiveModel>('prayerTimesCache');

  await Hive.openBox<String>('ayahAudioCache');
  await Hive.openBox<bool>('surahDownloads');
  _register(LocationHiveModelAdapter());
  await Hive.openBox<LocationHiveModel>('userLocationCache');
  _register(HadithHiveModelAdapter());
  await _openCacheBox<HadithHiveModel>('ahadithCache');
  await _openCacheBox<HadithHiveModel>('daily_hadith');

  await Hive.openBox<List>('ayah_bookmarks');
  await Hive.openBox<List>('hadith_bookmarks');
  await Hive.openBox<List>('page_bookmarks');
  _register(PlaceRecordModelAdapter());
  await Hive.openBox<PlaceRecordModel>('places');
  await Hive.openBox<bool>('places_meta');
  await _openCacheBox<String>('tafsirCache');
  _register(LastReadHiveModelAdapter());
  await Hive.openBox<LastReadHiveModel>('last_read');
  await Hive.openBox('prayerConfig');
}

void _register<T>(TypeAdapter<T> adapter) {
  if (!Hive.isAdapterRegistered(adapter.typeId)) Hive.registerAdapter(adapter);
}

/// Opens a box that only holds re-fetchable cached data. If the on-disk records
/// are incompatible with the current adapter schema (e.g. a field's type
/// changed under the same typeId, as `hadithNumber` did int -> String), the
/// stale box is discarded and reopened fresh rather than crashing on launch.
/// Never use this for boxes holding user data.
Future<Box<T>> _openCacheBox<T>(String name) async {
  try {
    return await Hive.openBox<T>(name);
  } catch (_) {
    await Hive.deleteBoxFromDisk(name);
    return await Hive.openBox<T>(name);
  }
}
