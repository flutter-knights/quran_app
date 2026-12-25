import 'package:flutter/foundation.dart';
import 'package:quran_app/core/di/service_locator.dart';

import 'data/quran_browse_service_impl.dart';
import 'domain/services/ayah_index.dart';
import 'domain/services/quran_browse_service.dart';
import 'domain/usecases/find_answer.dart';
import 'domain/usecases/find_in_book.dart';
import 'presentation/cubit/hadith_wording_cubit.dart';
import 'presentation/cubit/recent_searches_cubit.dart';
import 'presentation/cubit/search_cubit.dart';

void initSearch() {
  sl.registerLazySingleton<QuranBrowseService>(() => QuranBrowseServiceImpl());
  sl.registerLazySingleton(
    () => FindAnswer(
      ayat: compute((_) => readAyahKeys(), null).then(AyahIndex.new),
      getAdhkar: sl(),
      getBook: sl(),
    ),
  );
  sl.registerLazySingleton(() => FindInBook(sl()));
  sl.registerFactory(() => SearchCubit(sl(), sl()));
  sl.registerFactory(() => HadithWordingCubit(sl(), sl(), sl()));
  sl.registerLazySingleton(RecentSearchesCubit.new);
}
