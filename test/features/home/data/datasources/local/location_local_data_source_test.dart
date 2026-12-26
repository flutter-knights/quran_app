import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/features/home/data/datasources/local/location_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_config_signature.dart';
import 'package:quran_app/features/home/data/models/location_hive_model.dart';

void main() {
  test(
    'a refused location accuracy stays beside the prayer signature',
    () async {
      final dir = await Directory.systemTemp.createTemp('location');
      Hive.init(dir.path);
      Hive.registerAdapter(LocationHiveModelAdapter());
      addTearDown(() async {
        await Hive.close();
        await dir.delete(recursive: true);
      });
      final config = await Hive.openBox('prayerConfig');
      final source = LocationLocalDataSource(
        locationHiveBox: await Hive.openBox('userLocationCache'),
        configBox: config,
      );
      expect(source.accuracyRefused, isFalse);
      await source.markAccuracyRefused();
      await PrayerConfigSignatureStore(box: config).store('21.4_39.8_4_0');
      expect(source.accuracyRefused, isTrue);
    },
  );
}
