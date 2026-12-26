import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:quran_app/config/hive_config.dart';
import 'package:quran_app/config/hydrated_bloc_config.dart';
import 'package:quran_app/core/di/dependency_injection.dart';
import 'package:quran_app/features/bookmarks/domain/usecases/migrate_places.dart';

Future<void> openAppData() async {
  await initHydratedCubit();
  await initHive();
  await sl.reset();
  await initGetIt();
  (await sl<MigratePlaces>()()).fold(
    (f) => debugPrint('MigratePlaces failed: ${f.message}'),
    (_) {},
  );
}

bool isStorageFull(Object error) =>
    error is FileSystemException && error.osError?.errorCode == 28;
