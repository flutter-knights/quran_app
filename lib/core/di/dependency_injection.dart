import 'dart:ui' show PlatformDispatcher;

import 'package:quran_app/core/di/service_locator.dart';
import 'package:dio/dio.dart';
import 'package:just_audio/just_audio.dart';
import 'package:quran_app/features/adhkar/adhkar_di.dart';
import 'package:quran_app/features/ahadith/ahadith_di.dart';
import 'package:quran_app/features/ayah_share/ayah_share_di.dart';
import 'package:quran_app/features/bookmarks/bookmarks_di.dart';
import 'package:quran_app/features/home/home_di.dart';
import 'package:quran_app/features/notifications/notifications_di.dart';
import 'package:quran_app/features/qibla/qibla_di.dart';
import 'package:quran_app/features/settings/presentation/cubit/settings_cubit.dart';
import 'package:quran_app/features/tafsir/tafsir_di.dart';

import '../../features/quran_playback/playback_di.dart';
import '../../features/search/search_di.dart';
import '../../features/surah/presentation/pages/mushaf/mushaf_di.dart';
import '../../features/surah/last_read_di.dart';
import '../../features/surah/presentation/pages/surah_list/surah_list_di.dart';

export 'package:quran_app/core/di/service_locator.dart';

Future<void> initGetIt() async {
  sl.registerLazySingleton<AudioPlayer>(
    () => AudioPlayer(handleInterruptions: false),
  );
  sl.registerLazySingleton<Dio>(
    () => Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 20),
      ),
    ),
  );
  sl.registerSingleton<SettingsCubit>(
    SettingsCubit(device: PlatformDispatcher.instance.locale),
  );
  initHome();
  initQibla();
  initNotifications();
  initSurahList();
  initSearch();
  initMushaf();
  initTafsir();
  await initAhadith();
  initAhadithSearch();
  await initPlayback();
  initAyahShare();
  initBookmarks();
  initLastRead();
  initAdhkar();
}
