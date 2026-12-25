import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:hive_ce/hive.dart';
import 'package:quran_app/core/constants/assets_dir.dart';
import 'package:quran_app/core/di/service_locator.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_arabic_search_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/ahadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/daily_hadith_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/local/hadith_bookmark_local_data_source.dart';
import 'package:quran_app/features/ahadith/data/datasources/remote/ahadith_remote_data_source.dart';
import 'package:quran_app/features/ahadith/data/models/hadith_hive_model.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_repository_impl.dart';
import 'package:quran_app/features/ahadith/data/repositories/ahadith_search_repository_impl.dart';
import 'package:quran_app/features/ahadith/data/repositories/daily_hadith_repository_impl.dart';
import 'package:quran_app/features/ahadith/data/repositories/hadith_bookmark_repository_impl.dart';
import 'package:quran_app/features/ahadith/data/repositories/hadith_catalog_repository_impl.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/ahadith_search_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/daily_hadith_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_bookmark_repository.dart';
import 'package:quran_app/features/ahadith/domain/repositories/hadith_catalog_repository.dart';
import 'package:quran_app/features/ahadith/domain/usecases/check_hadith_source.dart';
import 'package:quran_app/features/ahadith/domain/usecases/delete_hadith_books.dart';
import 'package:quran_app/features/ahadith/domain/usecases/download_ahadith_book_use_case.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_daily_hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_book.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_bookmarks.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_books.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_books_space.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_hadith_by_number.dart';
import 'package:quran_app/features/ahadith/domain/usecases/get_local_hadith_texts.dart';
import 'package:quran_app/features/ahadith/domain/usecases/load_hadith_texts.dart';
import 'package:quran_app/features/ahadith/domain/usecases/remove_saved_hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/save_hadith.dart';
import 'package:quran_app/features/ahadith/domain/usecases/search_hadith_book.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/daily_hadith_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/download_book_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_bookmark_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_places_cubit.dart';
import 'package:quran_app/features/ahadith/presentation/cubit/hadith_text_size_cubit.dart';

Future<void> initAhadith() async {
  final chapters = await _readJson('all_chapters.json');
  final index = await _readJson('ahadith/index.json');

  sl.registerLazySingleton<HadithCatalogRepository>(
    () => HadithCatalogRepositoryImpl(index: index, chapters: chapters),
  );
  sl.registerLazySingleton(() => AhadithRemoteDataSource(dio: sl()));
  sl.registerLazySingleton(
    () => AhadithLocalDataSource(
      hadithBox: Hive.box<HadithHiveModel>('ahadithCache'),
    ),
  );
  sl.registerLazySingleton<AhadithRepository>(
    () => AhadithRepositoryImpl(local: sl(), remote: sl(), catalog: sl()),
  );
  sl.registerLazySingleton(() => GetHadithBooks(sl()));
  sl.registerLazySingleton(() => GetHadithBook(sl()));
  sl.registerLazySingleton(() => LoadHadithTexts(sl()));
  sl.registerLazySingleton(() => GetLocalHadithTexts(sl()));
  sl.registerLazySingleton(() => GetHadithByNumber(sl()));
  sl.registerLazySingleton(() => CheckHadithSource(sl()));

  sl.registerLazySingleton(
    () =>
        HadithBookmarkLocalDataSource(box: Hive.box<List>('hadith_bookmarks')),
  );
  sl.registerLazySingleton<HadithBookmarkRepository>(
    () => HadithBookmarkRepositoryImpl(dataSource: sl(), texts: sl()),
  );
  sl.registerLazySingleton(() => GetHadithBookmarks(sl()));
  sl.registerLazySingleton(() => SaveHadith(sl()));
  sl.registerLazySingleton(() => RemoveSavedHadith(sl()));
  sl.registerLazySingleton(
    () => HadithBookmarkCubit(
      getBookmarks: sl(),
      saveHadith: sl(),
      removeSaved: sl(),
      getHadith: sl(),
    ),
  );

  sl.registerLazySingleton(
    () => DownloadAhadithBookUseCase(ahadithRepository: sl()),
  );
  sl.registerLazySingleton(() => GetHadithBooksSpace(sl()));
  sl.registerLazySingleton(() => DeleteHadithBooks(sl(), sl()));
  sl.registerLazySingleton(
    () => DownloadBookCubit(
      downloadAhadithBookUseCase: sl(),
      deleteHadithBooks: sl(),
      localTexts: sl(),
    ),
  );
  sl.registerLazySingleton(HadithPlacesCubit.new);
  sl.registerLazySingleton(HadithTextSizeCubit.new);

  sl.registerLazySingleton(
    () => DailyHadithLocalDataSource(
      box: Hive.box<HadithHiveModel>('daily_hadith'),
    ),
  );
  sl.registerLazySingleton<DailyHadithRepository>(
    () => DailyHadithRepositoryImpl(local: sl(), ahadith: sl(), catalog: sl()),
  );
  sl.registerLazySingleton(() => GetDailyHadith(sl()));
  sl.registerFactory(() => DailyHadithCubit(getDailyHadith: sl()));
}

void initAhadithSearch() {
  sl.registerLazySingleton(AhadithArabicSearchLocalDataSource.new);
  sl.registerLazySingleton<AhadithSearchRepository>(
    () => AhadithSearchRepositoryImpl(
      index: sl(),
      local: sl(),
      remote: sl(),
      catalog: sl(),
    ),
  );
  sl.registerLazySingleton(() => SearchHadithBook(sl()));
}

Future<Map<String, dynamic>> _readJson(String name) async =>
    jsonDecode(
          await rootBundle.loadString(AssetsDir.jsonDir(name), cache: false),
        )
        as Map<String, dynamic>;
