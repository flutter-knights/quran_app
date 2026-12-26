---
name: new-feature
description: Scaffold a complete new feature following Clean Architecture (entity, model, data source, repository, use case, cubit, DI)
user-invocable: true
argument-hint: "<feature-name>"
---

# New Feature Scaffold

When the user asks to create a new feature, invoke these sub-skills in order using the Skill tool:

1. **`/new-entity`** — Create the entity + model pair
2. **`/new-usecase`** — Create the use case(s), repository interface/impl, data source
3. **`/new-cubit`** — Create the cubit + state
4. **`/new-screen`** — Create the screen/page with routing

After all sub-skills complete, finish with:

## 5. Dependency injection (`<feature_name>_di.dart`)
```dart
import 'package:quran_app/core/di/service_locator.dart';

void initFeatureName() {
  sl.registerLazySingleton(() => FeatureRemoteDataSource(dio: sl()));
  sl.registerLazySingleton<FeatureRepository>(
    () => FeatureRepositoryImpl(remoteDataSource: sl()),
  );
  sl.registerLazySingleton(() => GetItems(repository: sl()));
  sl.registerFactory(() => ItemsCubit(getItems: sl()));
}
```

## 6. Register in `core/di/dependency_injection.dart`
Call `initFeatureName()` alongside existing feature inits inside `initGetIt()`. An app-wide cubit is also provided in `AppScope` (`main.dart`).

## 7. Add the route

The path goes in `config/router/app_router.dart`, the `GoRoute` in `config/router/app_routes.dart` (see `/new-screen`).

## 8. Finish

- Strings in `PendingS` and both `lib/l10n/intl_*.arb` files.
- Tests in `test/features/<feature_name>/`; page tests use `tester.pumpApp(…)` from `test/support/app_harness.dart`.
- Add shared widgets and utils to `.claude/rules/feature-widgets.md`.

## Folder structure reference
```
lib/features/<feature_name>/
├── data/
│   ├── datasources/
│   │   ├── local/
│   │   └── remote/
│   ├── models/
│   └── repositories/<feature_name>_repository_impl.dart
├── domain/
│   ├── entities/
│   ├── repositories/<feature_name>_repository.dart
│   └── usecases/
├── presentation/
│   ├── cubit/
│   │   ├── <cubit_name>_cubit.dart
│   │   └── <cubit_name>_state.dart
│   ├── pages/
│   │   ├── <view_name>_page.dart
│   │   └── widgets/
│   ├── widgets/
│   └── utils/
└── <feature_name>_di.dart
```
