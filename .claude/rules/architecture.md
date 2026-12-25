---
description: Clean Architecture enforcement — layer boundaries and dependency direction for the Quran App
paths: ["lib/**/*.dart"]
---

# Architecture Rules

## Layer boundaries (STRICT)

- **Domain** → no imports from data/, config/, or presentation/. No Flutter framework imports.
  - ❌ No `package:flutter/*`, no `dart:ui`, no `generated/l10n.dart`, no `config/theme/*`, no `core/localization/*` or `core/widgets/*` (they pull Flutter in).
  - ✅ Pure Dart only: entities, abstract repos, use cases, enums, value objects.
  - Known exception: `notifications/domain/` (`prayer_strip_state_builder.dart`, `prayer_labels.dart`) uses `PrayerWording` and `DayWording`, because the pinned strip's texts are built outside the UI. Don't add more.
  - Any extension that uses strings, `Color`, `BuildContext` or widgets belongs in `features/<feature>/presentation/utils/`, never in `domain/`.
- **Data** → can import domain/, config/ and core/. No imports from presentation/.
- **Presentation** → can import domain/, config/, and core/. Never import data/ directly.
- **Core** → no feature imports, except the prayer notification scheduler (see `core-utilities.md`).

## Dependency injection

- GetIt, aliased `sl`. Import it from `core/di/service_locator.dart`; `core/di/dependency_injection.dart` pulls in every feature and is only for startup.
- Data sources, repositories, use cases: **LazySingleton**.
- Cubits: **Factory**, a new instance per screen (`registerFactoryParam` when it needs the route's args: `MushafCubit`, `AyahShareCubit`).
  - **App-wide cubits** share one instance, provided by `AppScope` in `main.dart`: `SettingsCubit` (`registerSingleton`), `FasilCubit`, `SavedAyatCubit`, `LastReadCubit`, `PlaybackCubit`, `DownloadBookCubit`, `SurahDownloadCubit`, `AlertsSyncCubit`, `AdhkarCatalogCubit`, `AdhkarProgressCubit`, `AdhkarPrefsCubit`, `LocationCubit`, `PrayerDayCubit` (`registerLazySingleton`) and `ReliabilityCubit` (a factory, created once there).
  - **Shared lazy singletons outside `AppScope`** are handed to a screen with `BlocProvider.value`: `HadithBookmarkCubit`, `HadithPlacesCubit` and `HadithTextSizeCubit` by `HadithScope`, `RecentSearchesCubit` by `SearchScope`.
  - Add a singleton only when two screens must see the same instance.
- Register in `features/<feature>/<feature>_di.dart`, called from `initGetIt()` in `core/di/dependency_injection.dart`.

## Caching

- Hive (`hive_ce`). Hive models (`LocationHiveModel`, `HadithHiveModel`…) live in `data/models/`, are named `*_model.dart` (the only files `build.yaml` generates adapters for), and never leak into domain/ or presentation/. Register each adapter and open its box in `config/hive_config.dart`.
- `_openCacheBox` deletes a box it cannot read, so it is only for data the app can fetch again, never for what the user saved.

## Naming conventions

- Use cases: verb + noun (`GetSurahList`, `GetDailyHadith`, `LoadPrayerDay`).
- Cubits: noun + `Cubit` (`MushafCubit`, `PrayerDayCubit`).
- Data sources: `<Entity>LocalDataSource`, `<Entity>RemoteDataSource`; an abstract class with an `…Impl` only when something swaps it (`TafsirRemoteDataSource`, `NotificationsNativeDataSource`).
- Repositories: `<Entity>Repository` (abstract in domain/) + `<Entity>RepositoryImpl` (in data/).
- Models: `<Entity>Model` or `<Entity>HiveModel`, extending or mapping to the domain `<Entity>`.

## Error handling

- Repositories and use cases that can fail return `Either<Failure, T>` (dartz).
- Map exceptions to `Failure` in the repository: `Failure.fromException(e)` routes `DioException` to `DioErrorHandler` and `LocationException` to `GeolocatorErrorHandler`, anything else to `UnknownFailure`. Catch `CacheException` yourself and return `CacheFailure`. Never let an exception escape a repository.
- `failure.message` is ready to show. Where the screen treats a cause differently (offline), test the type: `failure is NetworkFailure`.
