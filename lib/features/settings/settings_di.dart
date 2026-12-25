import 'dart:ui';

import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/settings/presentation/cubit/storage_cubit.dart';

void initSettings() {
  sl.registerSingleton<SettingsCubit>(
    SettingsCubit(device: PlatformDispatcher.instance.locale),
  );
  sl.registerFactory(
    () => StorageCubit(
      playback: sl(),
      booksSpace: sl(),
      tafsirSpace: sl(),
      clearTafsir: sl(),
    ),
  );
}
