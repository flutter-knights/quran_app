import '../../core/di/dependency_injection.dart';
import 'data/datasources/adhkar_local_data_source.dart';
import 'data/repositories/adhkar_repository_impl.dart';
import 'domain/repositories/adhkar_repository.dart';
import 'domain/usecases/get_adhkar.dart';
import 'presentation/cubit/adhkar_catalog_cubit.dart';
import 'presentation/cubit/adhkar_moment_cubit.dart';
import 'presentation/cubit/adhkar_prefs_cubit.dart';
import 'presentation/cubit/adhkar_progress_cubit.dart';

void initAdhkar() {
  sl.registerLazySingleton<AdhkarLocalDataSource>(
    AdhkarLocalDataSourceImpl.new,
  );
  sl.registerLazySingleton<AdhkarRepository>(() => AdhkarRepositoryImpl(sl()));
  sl.registerLazySingleton(() => GetAdhkar(sl()));
  sl.registerLazySingleton(() => AdhkarCatalogCubit(sl()));
  sl.registerLazySingleton(AdhkarProgressCubit.new);
  sl.registerLazySingleton(AdhkarPrefsCubit.new);
  sl.registerFactory(() => AdhkarMomentCubit(sl()));
}
