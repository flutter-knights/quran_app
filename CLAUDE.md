# CLAUDE.md

Guidance for Claude Code when working in this repository.

`quran_app` (الفرقان) is an Arabic-first Flutter app with four tabs, اليوم، المصحف، الأذكار، الحديث: the mushaf
(page and scroll reading, reading papers, three named فواصل, saved ayat, the «أماكني» sheet, Tafsir al-Muyassar and
ayah sharing as an image, a video or text), recitation playback and downloads, hadith books, adhkar and du'as,
one search over all of them, prayer times with adhan notifications, qibla, and settings.
`GLOSSARY.md` holds the domain words.

## Build & Run Commands

Built and tested with **Flutter 3.50.3**. `pubspec.lock` needs Flutter 3.47.0 and Dart 3.14.0 or newer, and the
`flutter` on `PATH` may be older: check `flutter --version` before you run anything. The project does not use FVM.

```bash
flutter pub get
flutter run
flutter analyze
flutter test
flutter test test/features/surah
dart run build_runner build --delete-conflicting-outputs
```

`flutter test` takes a folder or a file to run part of the suite. `build_runner` only generates the
Hive (`hive_ce`) adapters, for `*_model.dart` files (`build.yaml`); register each one in `lib/config/hive_config.dart`.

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

It fails unless both are signed with the same certificate as 1.2.0 (the debug key, the fallback in
`android/app/build.gradle.kts` when there is no `key.properties`), because an APK signed with another key cannot
install over the old one. Moving to a dedicated release key is a separate decision. Debug symbols go to
`release-symbols/<version>/` (gitignored): attach them to the GitHub release and keep them for
`flutter symbolize`. iOS: `flutter build ipa --split-debug-info=release-symbols/<version>/ios`.

## Git workflow

- Work on a branch, never directly on `main`.
- Changes reach `main` only through a GitHub pull request (`gh pr create --base main`). Never merge or push to `main` locally.
- Open the PR only after `analyze` and `test` are clean, and leave the merge to the owner unless they ask you to merge it.

## Architecture

Clean Architecture with Cubit. Each feature is self-contained:

```
lib/
├── config/            # startup.dart, router/, theme/, hive_config, hydrated_bloc_config, app_licences
├── core/
│   ├── constants/     # AssetsDir, AppThemeChoice, MushafPaper…
│   ├── di/            # service_locator.dart (sl), dependency_injection.dart (initGetIt)
│   ├── errors/        # exceptions.dart, failure.dart
│   ├── helper functions/   # note the space in the folder name
│   ├── localization/  # PendingS, Counted, DayWording
│   ├── notifications/ # prayer notification scheduler
│   ├── prayer/        # PrayerMoment, PrayerWording
│   ├── usecases/      # UseCase, StreamUseCase, NoParams
│   ├── utils/         # error handlers, ScreenWake, uthmaniText
│   └── widgets/       # the design kit: layout/, controls/, feedback/, type/, line/, icons/
├── features/<feature>/
│   ├── domain/        # entities, abstract repositories, use cases
│   ├── data/          # models (Hive models here), data sources, repository impls
│   ├── presentation/  # cubit/, pages/ (feature widgets in pages/**/widgets/), widgets/, utils/
│   └── <feature>_di.dart
├── generated/         # intl output, do not edit
└── l10n/              # ARB sources
```

## Key Patterns

- **Startup**: `main()` runs `AppStart`, which shows `SplashPage` while `openAppData()` (`config/startup.dart`) opens
  storage and GetIt, then builds `AppScope` (the app-wide cubits) and `QuranApp`. A failure shows `StartFailurePage` with a retry.
- **State**: `flutter_bloc` Cubits; `HydratedCubit` where state must survive a restart.
- **Errors**: repositories return `Either<Failure, T>` (dartz) and map exceptions to `Failure`
  subclasses (`DioErrorHandler.handle`, `GeolocatorErrorHandler.handle`).
- **DI**: GetIt `sl`. Data sources, repositories and use cases are lazy singletons; screen cubits are
  factories; app-wide cubits are provided once in `main.dart`.
- **Caching**: Hive. Hive models stay in `data/models/` and are registered in `config/hive_config.dart`.
- **Routing**: GoRouter. Paths are `AppRouter.*Path` in `config/router/app_router.dart`; routes are in `app_routes.dart`.
- **Theme**: `AppThemeChoice` (automatic, light, dark, sepia); read colours with `context.furqan` and write text with `AppText(role: TextRole.*)`.
- **Strings**: `PendingS.of(context)`, with every key also in both `lib/l10n/intl_*.arb`. Never edit `lib/generated/`, never run `intl_utils:generate`.
- **Loading**: skeletons via `AppSkeleton`, never a bare spinner.
- **Licences**: every bundled font, text or data set is credited in `config/app_licences.dart`; `test/tools/unused_assets_test.dart` fails on an icon, licence or data file nothing uses.

## Rules and skills

Rules in `.claude/rules/` load for the files their `paths:` frontmatter names:

- `architecture.md`: layer boundaries, DI, naming, error handling
- `design-principles.md`: KISS, DRY, separation of concerns, the design's own rules
- `state-management-patterns.md`: state shape, BlocBuilder vs BlocSelector vs BlocListener, side effects
- `routing-and-navigation.md`: route constants, tabs, transitions, `state.extra`, where cubits are provided
- `theming.md`: themes, colours, reading papers, typography, spacing, motion
- `icons.md`: `AppIcons` and directional icons
- `localization.md`: `PendingS`, both ARB files, wording, RTL
- `loading-states.md`: skeletons and progress
- `core-widgets.md`, `feature-widgets.md`, `core-utilities.md`: catalogues, check before writing new code
- `detail-screen-reuse.md`: screen layout reuse

Skills in `.claude/skills/`: `/feature-flow` (entry point for any non-trivial feature), `/new-feature`,
`/new-entity`, `/new-usecase`, `/new-cubit`, `/new-screen`, `/health-check`.

Specs and plans live in `docs/superpowers/specs/` and `docs/superpowers/plans/`; the app design is
`docs/superpowers/specs/2026-12-25-app-design-system-design.md`.
