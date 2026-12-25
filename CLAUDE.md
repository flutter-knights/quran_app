# CLAUDE.md

Guidance for Claude Code when working in this repository.

`quran_app` is an Arabic-first Flutter app: the mushaf (page and scroll reading, reading papers,
three named فواصل, saved ayat, the «أماكني» sheet and Tafsir al-Muyassar), recitation playback, hadith books, adhkar
and du'as (counted sets and occasion du'as), search, prayer times with adhan notifications, and settings.

## Build & Run Commands

The project builds with the global **Flutter 3.47.8** on `PATH`; it does not use FVM. Hive is `hive_ce`
(adapters from `hive_ce_generator`, registered through `lib/hive_registrar.g.dart`):

```bash
flutter pub get
flutter run
flutter analyze
flutter test
flutter test test/features/surah
dart run build_runner build --delete-conflicting-outputs
```

`flutter test` takes a folder or a file to run part of the suite. `build_runner` only generates the
Hive adapters, for `*_model.dart` files (`build.yaml`).

`test/tools/generate_mushaf_assets_test.dart` rewrites `assets/mushaf/**`, so it is skipped unless
`GENERATE_MUSHAF_ASSETS=true` is set. Regenerate the mushaf only when its layout or fonts change:
`GENERATE_MUSHAF_ASSETS=true flutter test test/tools/generate_mushaf_assets_test.dart --concurrency=1`.
It writes 16-level lossless WebP pages through `cwebp` (`brew install webp`).
For a change to the surah headers only, render the header pages into a scratch folder and splice
their header bands into the committed art, so no other pixel moves:
`GENERATE_MUSHAF_ASSETS=true MUSHAF_HEADER_PAGES_ONLY=true MUSHAF_OUTPUT_DIR=<scratch> flutter test test/tools/generate_mushaf_assets_test.dart --concurrency=1`,
then `python3 scripts/mushaf_header_band.py splice --render <scratch>` and `python3 scripts/mushaf_header_band.py gate`.

There is no CI workflow. Run `analyze` and `test` locally before pushing; both must be clean.

## Release

`scripts/build_release.sh` builds two APKs into `build/release/`:

- `al-furqan-<version>.apk`: for any Android phone (32- and 64-bit ARM).
- `al-furqan-<version>-arm64.apk`: smaller, for 64-bit phones (almost every phone since 2019).

It fails unless both are signed with the same certificate as 1.2.0 (today this Mac's debug key, the
fallback in `android/app/build.gradle.kts`), because an APK signed with another key cannot install
over the old one. Moving to a dedicated release key is a separate decision. Debug symbols go to
`release-symbols/<version>/` (gitignored): attach them to the GitHub release and keep them for
`flutter symbolize`. iOS: `flutter build ipa --split-debug-info=release-symbols/<version>/ios`.

Localization regenerates from `lib/l10n/intl_*.arb` through the flutter_intl IDE extension on save.
Do not run `intl_utils:generate` by hand, and never edit `lib/generated/`.

## Git workflow

- Work on a branch, never directly on `main`.
- Changes reach `main` only through a GitHub pull request (`gh pr create --base main`). Never merge or push to `main` locally.
- Open the PR only after `analyze` and `test` are clean, and leave the merge to the owner unless they ask you to merge it.

## Architecture

Clean Architecture with Cubit. Each feature is self-contained:

```
lib/
├── config/            # router/app_router.dart, theme/, hive_config, hydrated_bloc_config
├── core/
│   ├── constants/     # AssetsDir, ColorPalette, MushafPaper…
│   ├── di/            # GetIt (sl) setup
│   ├── errors/        # exceptions.dart, failure.dart
│   ├── helper functions/   # note the space in the folder name
│   ├── notifications/ # prayer notification scheduler
│   ├── usecases/      # UseCase, StreamUseCase, NoParams
│   ├── utils/         # DioErrorHandler, GeolocatorErrorHandler
│   └── widgets/       # shared widgets; design/ holds the design-system kit
├── features/<feature>/
│   ├── domain/        # entities, abstract repositories, use cases
│   ├── data/          # models (Hive models here), data sources, repository impls
│   ├── presentation/  # cubit/, pages/ (feature widgets in pages/**/widgets/), utils/
│   └── <feature>_di.dart
├── generated/         # intl output, do not edit
└── l10n/              # ARB sources
```

## Key Patterns

- **State**: `flutter_bloc` Cubits; `HydratedCubit` where state must survive a restart.
- **Errors**: repositories return `Either<Failure, T>` (dartz) and map exceptions to `Failure`
  subclasses (`DioErrorHandler.handle`, `GeolocatorErrorHandler.handle`).
- **DI**: GetIt `sl`. Data sources, repositories and use cases are lazy singletons; screen cubits are
  factories; app-wide cubits are singletons provided once in `main.dart`.
- **Caching**: Hive. Hive models stay in `data/models/` and are registered in `config/hive_config.dart`.
- **Routing**: GoRouter in `config/router/app_router.dart`; path constants are `AppRouter.*Path`.
- **Theme**: `ColorPalette` drives light and dark themes; read colours with `context.colorScheme`,
  text styles with `TS.*`.
- **Loading**: skeletons via `skeletonizer`, never a bare spinner.

## Rules and skills

Rules in `.claude/rules/` load for the files their `paths:` frontmatter names:

- `architecture.md`: layer boundaries, DI, naming, error handling
- `design-principles.md`: KISS, DRY, separation of concerns
- `state-management-patterns.md`: state shape, BlocBuilder vs BlocSelector vs BlocListener, side effects
- `routing-and-navigation.md`: route constants, transitions, `state.extra`, where cubits are provided
- `theming.md`: palette, colour scheme, typography, card styling
- `icons.md`: HugeIcons and directional arrows
- `localization.md`: `S.of(context)` vs `S.current`, RTL, enum extensions
- `loading-states.md`: skeletons
- `core-widgets.md`, `feature-widgets.md`, `core-utilities.md`: catalogues, check before writing new code
- `detail-screen-reuse.md`: screen layout reuse

Skills in `.claude/skills/`: `/feature-flow` (entry point for any non-trivial feature), `/new-feature`,
`/new-entity`, `/new-usecase`, `/new-cubit`, `/new-screen`, `/health-check`.

Specs and plans live in `docs/superpowers/specs/` and `docs/superpowers/plans/`.
