import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler.dart';
import 'package:quran_app/core/notifications/prayer_notification_scheduler_impl.dart';
import 'package:quran_app/features/home/data/datasources/local/city_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/local/location_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_config_signature.dart';
import 'package:quran_app/features/home/data/datasources/local/prayer_times_local_data_source.dart';
import 'package:quran_app/features/home/data/datasources/remote/location_remote_data_source.dart';
import 'package:quran_app/features/home/data/datasources/remote/prayer_time_remote_data_source.dart';
import 'package:quran_app/features/home/data/models/location_hive_model.dart';
import 'package:quran_app/features/home/data/models/prayer_times_hive_model.dart';
import 'package:quran_app/features/home/data/repositories/city_repository_impl.dart';
import 'package:quran_app/features/home/data/repositories/location_repository_impl.dart';
import 'package:quran_app/features/home/data/repositories/prayer_times_repository_impl.dart';
import 'package:quran_app/features/home/domain/repositories/city_repository.dart';
import 'package:quran_app/features/home/domain/repositories/location_repository.dart';
import 'package:quran_app/features/home/domain/repositories/prayer_times_repository.dart';
import 'package:quran_app/features/home/domain/usecases/check_location_access.dart';
import 'package:quran_app/features/home/domain/usecases/choose_city.dart';
import 'package:quran_app/features/home/domain/usecases/load_prayer_day.dart';
import 'package:quran_app/features/home/domain/usecases/load_prayer_month.dart';
import 'package:quran_app/features/home/domain/usecases/get_prayer_calendar.dart';
import 'package:quran_app/features/home/domain/usecases/get_saved_location.dart';
import 'package:quran_app/features/home/domain/usecases/open_location_settings_for.dart';
import 'package:quran_app/features/home/domain/usecases/pre_cache_prayer_times.dart';
import 'package:quran_app/features/home/domain/usecases/refresh_location.dart';
import 'package:quran_app/features/home/domain/usecases/request_location_access.dart';
import 'package:quran_app/features/home/domain/usecases/search_cities.dart';
import 'package:quran_app/features/home/presentation/cubit/city_list_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_calendar_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/prayer_day_cubit.dart';
import 'package:quran_app/features/home/presentation/cubit/location_cubit.dart';

void initHome() {
  final prayerTimesBox = Hive.box<PrayerTimesHiveModel>('prayerTimesCache');
  final locationHiveBox = Hive.box<LocationHiveModel>('userLocationCache');

  // Data sources
  sl.registerLazySingleton(
    () => PrayerTimesLocalDataSource(prayerTimesBox: prayerTimesBox),
  );
  sl.registerLazySingleton(
    () => LocationLocalDataSource(
      locationHiveBox: locationHiveBox,
      configBox: Hive.box('prayerConfig'),
    ),
  );
  sl.registerLazySingleton(() => LocationRemoteDataSource(dio: sl()));
  sl.registerLazySingleton(() => PrayerTimeRemoteDataSource(dio: sl()));
  sl.registerLazySingleton(CityLocalDataSource.new);

  // Repositories
  sl.registerLazySingleton<LocationRepository>(
    () => LocationRepositoryImpl(
      locationLocalDataSource: sl(),
      locationRemoteDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<PrayerTimesRepository>(
    () => PrayerTimesRepositoryImpl(
      prayerTimeRemoteDataSource: sl(),
      prayerTimesLocalDataSource: sl(),
      signatureStore: PrayerConfigSignatureStore(box: Hive.box('prayerConfig')),
    ),
  );

  sl.registerLazySingleton<CityRepository>(
    () => CityRepositoryImpl(local: sl()),
  );

  // UseCases
  sl.registerLazySingleton(() => LoadPrayerDay(prayerTimesRepository: sl()));

  sl.registerLazySingleton(
    () => PreCachePrayerTimes(prayerTimesRepository: sl()),
  );
  sl.registerLazySingleton(
    () => GetPrayerCalendar(prayerTimesRepository: sl()),
  );
  sl.registerLazySingleton(() => LoadPrayerMonth(prayerTimesRepository: sl()));
  sl.registerLazySingleton(() => GetSavedLocation(locationRepository: sl()));
  sl.registerLazySingleton(() => CheckLocationAccess(locationRepository: sl()));
  sl.registerLazySingleton(() => ChooseCity(locationRepository: sl()));
  sl.registerLazySingleton(() => RefreshLocation(locationRepository: sl()));
  sl.registerLazySingleton(
    () => RequestLocationAccess(locationRepository: sl()),
  );
  sl.registerLazySingleton(
    () => OpenLocationSettingsFor(locationRepository: sl()),
  );

  sl.registerLazySingleton(() => const SearchCities());

  // Cubit
  sl.registerFactory(
    () => CityListCubit(cityRepository: sl(), searchCities: sl()),
  );
  sl.registerLazySingleton(() => PrayerDayCubit(loadPrayerDay: sl()));
  sl.registerFactory(
    () => PrayerCalendarCubit(getPrayerCalendar: sl(), loadPrayerMonth: sl()),
  );
  sl.registerLazySingleton(
    () => LocationCubit(
      getSavedLocation: sl(),
      checkLocationAccess: sl(),
      refreshLocation: sl(),
      requestLocationAccess: sl(),
      openLocationSettingsFor: sl(),
      chooseCity: sl(),
    ),
  );

  // Notifications
  sl.registerLazySingleton<PrayerNotificationScheduler>(
    () => PrayerNotificationSchedulerImpl(
      plugin: FlutterLocalNotificationsPlugin(),
    ),
  );
}
