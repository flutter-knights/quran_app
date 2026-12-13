# Location cache-first Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One saved location read by every location consumer, refreshed silently by an app-wide `LocationCubit`, with the permission dialog only on a tap, and a prayer cache that is replaced only after new times arrive.

**Architecture:** `LocationRepository` splits into a saved-location read, a silent check, a silent refresh, an access request and a settings opener. `LocationCubit` (app-wide, `main.dart`) owns triggers, rate limits and the location issue. Home, the header, Qibla and onboarding read it. `GetDailyPrayerContext` takes a location and yields cached-then-fresh prayer times.

**Tech Stack:** Flutter (the global SDK on `PATH`), flutter_bloc, get_it (`sl`), dartz `Either`, hive_ce, geolocator 14, dio 5, equatable, mocktail, bloc_test, fake_async.

**Spec:** `docs/superpowers/specs/2026-12-12-location-cache-first-design.md` (read it with this plan; the "Rules the cubit keeps" and the `requestAndRefresh()` table are normative).

## Global Constraints

- No comments or doc comments in new or changed code; no redundant type annotations (`~/.claude/CLAUDE.md`).
- Layers per `.claude/rules/architecture.md`: domain is pure Dart (no Flutter, no `S`); presentation never imports `data/`.
- States: `sealed`/`final` + `Equatable` with complete `props`; `if (isClosed) return;` before every emit after an `await` (`.claude/rules/state-management-patterns.md`).
- New user-facing strings go in `lib/core/localization/pending_s.dart` as one `String get key => _ar ? '…' : '…';` per key (single quotes, apostrophes escaped as `\'`), and the same key with exactly the same text goes into `lib/l10n/intl_ar.arb` and `lib/l10n/intl_en.arb` as `"key": "…"` plus `"@key": {}`; `test/core/localization/pending_s_test.dart` checks they match. `lib/generated/` is never regenerated. Read them with `PendingS.of(context)` in `build` and `PendingS.current` in callbacks.
- Text uses `TS.*`; colours use `context.colorScheme`; icons in home/header use HugeIcons (`.claude/rules/theming.md`, `icons.md`).
- Task 1's commit also adds `GLOSSARY.md`, the spec and this plan.
- Every task ends with `flutter analyze --no-fatal-infos` clean and the full `flutter test` green; each Step 4 runs both.
- Tests that need time inject `DateTime Function() now` and drive it with a mutable variable; `package:clock` is not a direct dependency.
- Mocks of cubits passed to `BlocProvider<T>.value` are declared `class _MockX extends MockCubit<S> implements X {}`.
- Format only the files a task touches: each Step 4 starts with `dart format $(git diff --name-only --diff-filter=d -- '*.dart') $(git ls-files --others --exclude-standard -- '*.dart')`; never `dart format lib test`.
- Never stage `pubspec.lock`, `macos/` or `windows/`: they carry the owner's uncommitted local changes.
- Commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **Upgrade from 1.2.1:** an existing `userLocationCache` entry, prayer cache and `prayer_config_signature` load home with no skeleton beyond the first frame and no network call. Test in Task 4.
2. **"Not now" in onboarding, then home:** no permission dialog appears; home shows the recovery card with "Enable". Test in Task 5.
3. **Offline launch with a saved location and cached times:** prayer content shows; no error card; no wait. Test in Task 4.
4. **Nominatim replies 200 with `{"error": "Unable to geocode"}`:** the coordinates are saved. Test in Task 1.
5. **Locale switch with a saved location that has no names:** the header shows the Arabic or English "Your location" fallback, never an empty line. Test in Task 5.

---

### Task 1: Location data

**Files:**
- Create: `lib/features/home/domain/entities/location_issue.dart`
- Modify: `lib/features/home/domain/entities/location.dart`
- Modify: `lib/features/home/domain/repositories/location_repository.dart`
- Create: `lib/features/home/domain/usecases/get_saved_location.dart`, `check_location_access.dart`, `refresh_location.dart`, `request_location_access.dart`, `open_location_settings_for.dart`
- Modify: `lib/features/home/data/datasources/remote/location_remote_data_source.dart`
- Modify: `lib/features/home/data/datasources/local/location_local_data_source.dart`
- Modify: `lib/features/home/data/repositories/location_repository_impl.dart`
- Modify: `lib/features/home/home_di.dart`
- Test: `test/features/home/data/repositories/location_repository_impl_test.dart`, `test/features/home/data/datasources/remote/location_remote_data_source_test.dart`, `test/features/home/domain/entities/location_test.dart` (new)

**Interfaces:**
- Produces:
  - `enum LocationIssue { denied, blocked, serviceOff, unavailable }`
  - `class Location extends Equatable` (same fields), `bool get hasCityName` (`city` or `enCity` non-empty), `bool get hasCountry` (`country` or `enCountry` non-empty)
  - `LocationRepository`: `Location? getSaved()`, `Future<Either<Failure, Unit>> checkAccess()`, `Future<Either<Failure, Location>> refresh({bool allowNameFillIn = false})`, `Future<Either<Failure, Unit>> requestAccess()`, `Future<Either<Failure, Unit>> openSettingsFor(LocationIssue issue)`; the old `Stream<Either<Failure, Location>> getCurrentLocation()` stays until Task 6.
  - `GetSavedLocation` with a synchronous `Location? call()` (it does not extend `UseCase`, because the cubit's initial state needs the value synchronously).
  - Use cases (each `UseCase<T, P>`): `CheckLocationAccess` (`Either<Failure, Unit>`, `NoParams`), `RefreshLocation` (`Either<Failure, Location>`, `const RefreshLocationParams({bool allowNameFillIn = false})`), `RequestLocationAccess` (`Either<Failure, Unit>`, `NoParams`), `OpenLocationSettingsFor` (`Either<Failure, Unit>`, `LocationIssue`).
  - `LocationRemoteDataSource({required Dio dio, GeolocatorPlatform? geolocator})` with `Future<void> checkAccess()`, `Future<void> requestAccess()`, `Future<Position> getPosition()`, `Future<bool> openAppSettings()`, `Future<bool> openLocationSettings()`, `Future<Location> reverseGeocode(double latitude, double longitude)`; `determinePosition()` stays until Task 6.
  - Imports: the data source, the repository and both their tests import geolocator as `import 'package:geolocator/geolocator.dart' as geo;`, so geolocator's `LocationServiceDisabledException` and `PermissionDeniedException` never clash with the app's `core/errors/exceptions.dart` classes.

- [ ] **Step 1: Write the failing tests**

`location_test.dart`: `two Locations with equal fields are equal`, `hasCityName is false for null and empty names`, `hasCountry is true when only enCountry is set`.

`location_remote_data_source_test.dart` (mock `GeolocatorPlatform` with mocktail, passed through the constructor; mock `Dio`):
- `checkAccess never calls requestPermission` (mock named `platform`: `verifyNever(() => platform.requestPermission())`; `isLocationServiceEnabled` → true and `checkPermission` → `denied` throws `LocationPermissionDeniedException`).
- `requestAccess requests even when the service is off` (`isLocationServiceEnabled` → false, `checkPermission` → denied; expect `requestPermission` called once, then throws `LocationServiceDisabledException` after a grant).
- `getPosition maps geolocator's LocationServiceDisabledException to the app's` and the same for `PermissionDeniedException` → `LocationPermissionDeniedException`.
- `requestAccess maps PermissionRequestInProgressException to LocationTimeoutException`.
- `requestAccess maps a deniedForever request result to LocationPermissionDeniedForeverException even when checkPermission says denied`.
- `requestAccess with permission already granted does not call requestPermission`.
- `reverseGeocode sends rounded coordinates and an 8 s receiveTimeout` (capture `Options`; `options.receiveTimeout == Duration(seconds: 8)`; `queryParameters['lat'] == roundCoordinate(lat)`).
- Keep the existing `requests use rounded coordinates, entity keeps precise ones`, rewritten for `reverseGeocode`.

In `location_repository_impl_test.dart`, re-stub the four existing top-level stream tests on `remote.reverseGeocode(any(), any())` instead of `remote.getCurrentLocation(any())`; they stay until Task 6.

`location_repository_impl_test.dart`, new group `refresh` (local is a mock with an in-memory `getCached`/`cache` pair):
- `refresh never requests permission`.
- `nothing saved, lookup succeeds: saves the full location`.
- `nothing saved, lookup throws DioException: saves coordinates with null names`.
- `a 200 reply with {"error": ...} saves the coordinates` (stub `reverseGeocode` to throw the `TypeError`/`NoSuchMethodError` `LocationModel.fromJson` raises) — Review Focus 4.
- `moved 25 km, lookup fails: new coordinates, city null, previous country and enCountry kept`.
- `moved 25 km, reply has no country: previous country kept`.
- `moved 5 km with names saved: nothing is written`.
- `moved 5 km without a city name and allowNameFillIn false: no lookup`.
- `moved 5 km without a city name and allowNameFillIn true: names saved on the saved coordinates`.
- `a failed check returns Left and leaves the saved location untouched` (`verifyNever(() => local.cache(any()))`).
- `a cache write failure returns CacheFailure`.
- `refresh returns getSaved(), a plain Location` (`result.runtimeType == Location`), including after a full-success lookup.
- `openSettingsFor(denied) is a no-op returning Right`; `openSettingsFor(blocked) opens app settings`; `openSettingsFor(serviceOff) opens location settings`; `a false return or a PlatformException from settings is a Left(UnknownFailure)`.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/features/home/data test/features/home/domain/entities/location_test.dart`
Expected: FAIL (missing `LocationIssue`, `reverseGeocode`, `refresh`).

- [ ] **Step 3: Implement**

- `Location`: extend `Equatable`, `props` all six fields, add the two getters.
- `LocationLocalDataSource.cache`: wrap the put in `try`/`catch` and throw `CacheException(PendingS.current.failure_cache)`.
- `checkAccess()` checks the location service first, then the permission, as `determinePosition` does today.
- `requestAccess()`: (1) `checkPermission()`; if `denied`, call `requestPermission()` and keep its return value as the result (never re-read it with `checkPermission`, which on Android reports `denied` for a permanent denial); (2) check the location service; (3) throw from the kept value: `deniedForever` → `LocationPermissionDeniedForeverException`, `denied` → `LocationPermissionDeniedException`, service off → `LocationServiceDisabledException`. The repository's `checkAccess`/`requestAccess` are `try` → `Right(unit)` / `Left(Failure.fromException(e))` wrappers; `openSettingsFor` maps `false` or an exception to `Left(UnknownFailure(PendingS.current.failure_unexpected))`.
- `LocationRemoteDataSource`: store `geolocator ?? geo.GeolocatorPlatform.instance` and use it for every call (including the old `determinePosition`). `reverseGeocode` replaces `getCurrentLocation(Position)`; both Nominatim calls pass `Options(headers: …, receiveTimeout: const Duration(seconds: 8))`. The old stream in `LocationRepositoryImpl.getCurrentLocation()` calls `reverseGeocode(position.latitude, position.longitude)`.
- `LocationRepositoryImpl.refresh`: `checkAccess` → `getPosition` → save rule (spec "Save rule", with `hasCityName`/`hasCountry`) → `Right(getSaved()!)`. Every branch writes a newly built plain `Location` (never the `LocationModel` from the lookup). Wrap every lookup call in a catch-all for the "any lookup error" branch. Map exceptions with `Failure.fromException`; catch `CacheException` → `CacheFailure(PendingS.current.failure_cache)`. Distance via `geo.Geolocator.distanceBetween`.
- `home_di.dart`: register the five use cases as lazy singletons.

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test && flutter analyze --no-fatal-infos`
Expected: all pass; no analyzer issues.

- [ ] **Step 5: Commit**

```bash
git add lib/features/home test/features/home GLOSSARY.md docs/superpowers/specs/2026-12-12-location-cache-first-design.md docs/superpowers/plans/2026-12-12-location-cache-first.md
git commit -m "feat(location): split the location repository into read, check, refresh and access" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

### Task 2: Prayer cache

**Files:**
- Modify: `lib/features/home/domain/repositories/prayer_times_repository.dart`
- Modify: `lib/features/home/data/repositories/prayer_times_repository_impl.dart`
- Modify: `lib/features/home/data/datasources/local/prayer_config_signature.dart`
- Test: `test/features/home/data/repositories/prayer_times_repository_impl_test.dart`, `test/features/home/data/datasources/local/prayer_config_signature_test.dart`

**Interfaces:**
- Produces:
  - `PrayerTimesRepository.isCurrent(Location location, {int method = 3, int school = 0})` → `bool` (writes nothing).
  - `PrayerTimesRepository.cachedDayFor(DateTime now)` → `PrayerTimes?` (today, or tomorrow after Isha; writes nothing).
  - `PrayerConfigSignatureStore.stored` → `String?`, `Future<void> store(String signature)`; `hasChangedAndStore` is removed.
  - `getPrayerTimes` keeps its signature; `GetDailyPrayerContext` is untouched in this task.

- [ ] **Step 1: Write the failing tests**

In `prayer_times_repository_impl_test.dart` (existing harness: real Hive box for the signature store, mocked remote/local):
- `a signature change with a failing remote keeps the cache and the old signature` (`verifyNever(() => local.clearCache())`; `store.stored` unchanged; result is `Left`).
- `a signature change that succeeds clears, caches, then stores the signature` (`verifyInOrder([clearCache, cache])`, then `store.stored == newSig`).
- `an older fetch that finishes after a newer request writes nothing` (two `getPrayerTimes` calls for signatures A then B, A's remote completes last via `Completer`; `verify(() => local.cache(listB)).called(1)`, `verifyNever(() => local.cache(listA))`; A's call still returns `Right`).
- `a re-request of the stored signature drops an older in-flight fetch for another signature`.
- `a pre-cache that finishes after a signature change writes nothing`.
- `a month-rollover fetch that finishes after a signature change writes nothing`.
- `preCacheMonth skips when isCurrent is false` (`verifyNever(() => remote.getPrayerTimesList(any(), ...))`).
- `cache writes run one at a time` (second write's `clearCache` starts only after the first `cache` completes; drive with `Completer`s).
- `isCurrent and cachedDayFor write nothing` (`verifyNever` on `cache`/`clearCache`; `store.stored` unchanged).
- `cachedDayFor returns tomorrow after Isha` (reuse the existing after-Isha fixture).

Existing tests: in `after-Isha: returns tomorrow wholesale` and `preCacheMonth fetches and caches when target month is missing`, pull the inline `PrayerConfigSignatureStore(box: box)` out into a `store` variable in `setUp`, then seed it first with `await store.store(buildPrayerConfigSignature(latitude: …, longitude: …, method: 3, school: 0))` and nothing else (a null latest-requested passes the guard); keep their assertions, including the pinned `year: 2025, month: 7`. New remote stubs and `verifyNever`s pass all four named arguments, using `any(named: …)` where the value does not matter, as `prayer_times_get_cached_for_date_test.dart` does.

New upgrade and offline tests (Review Focus 1 and 3): `a stored 1.2.1 signature for these inputs is current and today is read with no remote call` (seed the box with `buildPrayerConfigSignature(...)`, stub `local.getCached`; `isCurrent` true; `verifyNever(() => remote.getPrayerTimesList(any(), method: any(named: 'method'), school: any(named: 'school'), year: any(named: 'year'), month: any(named: 'month')))`).

`prayer_config_signature_test.dart`: delete the `hasChangedAndStore` test; add `stored is null until store is called`, `store persists the signature`.

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/features/home/data`
Expected: FAIL (`isCurrent`, `cachedDayFor`, `stored` undefined).

- [ ] **Step 3: Implement**

- In-memory `String? _latestRequested`; every `getPrayerTimes` sets it first. Every write path (signature change, `_fetchAndCacheRemote`, `preCacheMonth`) checks, inside the lock and immediately before writing, that `_latestRequested` is null or equals the write's signature, and (for `_fetchAndCacheRemote` and `preCacheMonth`) that the stored signature equals it.
- Lock: a private `Future<void> _writes = Future.value()` chain; `Future<T> _locked<T>(Future<T> Function() body)` appends to it and keeps the chain alive when `body` throws (`_writes = next.then((_) {}, onError: (_) {})`).
- Signature change and month rollover: fetch → (locked: check, then for a signature change `clearCache`, `cache`, `store`; for a rollover `cache`) → the day to return is picked from the fetched list by a private `_dayIn(List<PrayerTimes> days, DateTime now)` that matches `PrayerTimes.key` against `formatKey(date: …)` and applies the same today/after-Isha rule as `cachedDayFor`, else `Left(UnknownFailure(...))` as today. It returns that day whether or not the write ran. Fetch failure → `Left`, nothing written.
- Extract the existing today/after-Isha selection into `cachedDayFor` and reuse it in `getPrayerTimes`.

- [ ] **Step 4: Run to verify they pass**

Run: `flutter test && flutter analyze --no-fatal-infos`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib/features/home test/features/home
git commit -m "fix(prayer): replace the prayer cache only after new times arrive" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

### Task 3: `LocationCubit`

**Files:**
- Create: `lib/features/home/presentation/cubit/location_cubit.dart`, `lib/features/home/presentation/cubit/location_state.dart` (part), `lib/features/home/presentation/cubit/location_request_result.dart`, `lib/features/home/presentation/utils/location_issue_mapping.dart`
- Modify: `lib/features/home/home_di.dart`, `lib/main.dart`
- Modify: `.claude/rules/architecture.md`, `.claude/rules/routing-and-navigation.md` (add `LocationCubit` to the app-wide cubit lists)
- Test: `test/features/home/presentation/cubit/location_cubit_test.dart` (new), `test/features/home/presentation/utils/location_issue_mapping_test.dart` (new)

**Interfaces:**
- Consumes: Task 1 use cases and `LocationIssue`.
- Produces:
  - `LocationCubit({required GetSavedLocation getSavedLocation, required CheckLocationAccess checkLocationAccess, required RefreshLocation refreshLocation, required RequestLocationAccess requestLocationAccess, required OpenLocationSettingsFor openLocationSettingsFor, DateTime Function()? now, bool startAutomatically = true})`. With `startAutomatically` true the constructor runs the launch `refresh()` and creates the `AppLifecycleListener(onResume: refresh)`; tests pass `false` and call `refresh()` themselves, except the lifecycle test.
  - `requestAccess()` and `requestAndRefresh()` are not `async`: they store and return the running future, so tests can assert `identical(first, second)`. After joining an in-flight refresh, `requestAndRefresh()`: a joined `Right` with a city name returns `refreshed` (no second fix); a joined `Right` without one runs one refresh allowing the fill-in and maps its `Right`/`Left` to `refreshed`/`failed`; a `Left` falls through to the table using the updated `issue`.
  - Public `refresh()` is the automatic, rate-limited path (launch and resume); the 5 and 30 min windows are measured from the end of the last refresh. Taps and the post-grant refresh use a private unthrottled path `_refreshNow({required bool allowNameFillIn})`; both pass `allowNameFillIn: true` (a grant is user-initiated) and record the fill-in timestamp. Both share one in-flight `Future<Either<Failure, Location>>?`, so `requestAndRefresh` reads `Right`/`Left` from it. "A fill-in was tried" means the cubit passed `allowNameFillIn: true`.
  - `final class LocationState extends Equatable { const LocationState({this.saved, this.issue}); final Location? saved; final LocationIssue? issue; LocationState copyWith({Location? saved, LocationIssue? issue, bool clearIssue = false}); }`
  - `enum LocationRequestResult { refreshed, failed, notAllowed, openedSettings }`
  - `Future<void> refresh()`, `Future<LocationIssue?> requestAccess()`, `Future<LocationRequestResult> requestAndRefresh()`
  - `LocationIssue issueFrom(Failure failure)`, a public top-level function in `lib/features/home/presentation/utils/location_issue_mapping.dart` (presentation, since it reads `Failure` subclasses), used by the cubit and by Task 4's interim Qibla call sites.
  - Registered with `sl.registerLazySingleton(() => LocationCubit(...))`; provided in `main.dart` as `BlocProvider(create: (_) => sl<LocationCubit>(), lazy: false)` (the only app-wide cubit created eagerly, so the launch refresh starts with the app).

- [ ] **Step 1: Write the failing tests** (mocktail use cases with `registerFallbackValue(NoParams())`, `registerFallbackValue(const RefreshLocationParams())` and `registerFallbackValue(LocationIssue.denied)` in `setUpAll`; a mutable `now` for time; `startAutomatically: false` except in the lifecycle tests, which use `TestWidgetsFlutterBinding.ensureInitialized()` and send lifecycle states through the platform channel, as Flutter's own `app_lifecycle_listener_test.dart` does: `TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage('flutter/lifecycle', const StringCodec().encodeMessage(state.toString()), (_) {})`, sending `inactive` then `resumed`; `handleAppLifecycleStateChanged` is `@protected` and fails analyze)

Rule 1 — one in flight:
- `two refresh calls run one fix` (`verify(() => refreshLocation(any())).called(1)`).
- `a repeated requestAndRefresh returns the running future`; `a repeated requestAccess returns the running future`.
Rule 2 — no dialog without a tap:
- `refresh never calls RequestLocationAccess`.
Rule 3 — check first:
- `a passing check clears the issue before the fix` (start from a state with `issue: denied`, since Equatable drops a repeated `null`; state emits `issue: null` while `refreshLocation` is still pending on a `Completer`).
- `a failing check records the issue and runs no fix`.
Rule 4: `a Left from refresh leaves saved unchanged`.
Rule 5:
- `a blocked from a request survives a check's denied`.
- `the first check after openSettingsFor replaces blocked`.
- `a blocked from a check is replaced by a later denied`.
Rule 6 — limits (goal 5):
- `a cold launch refreshes`; `a resume within 30 min of a success does not refresh`; `a resume after 31 min does`; `a resume with blocked or serviceOff always refreshes`; `a resume within 5 min of unavailable does not refresh`.
- `the fill-in is allowed on a tap and after 6 hours, not otherwise` (capture `RefreshLocationParams.allowNameFillIn`).
Rule 7:
- `requestAccess waits for an in-flight check before requesting`.
- `requestAccess clears the issue on a grant and starts a refresh it does not await`.
- `requestAccess returns the issue on a Left`.
Dialog: `a resume during requestAccess, before or after the grant, gives one fix`.
Table (one test per row and outcome): `denied then serviceOff, settings cannot open → failed`, `blocked → openedSettings`, `serviceOff → openedSettings`, `settings cannot open → failed`, `denied then grant then Right → refreshed`, `denied then grant then Left → failed`, `denied then serviceOff → openedSettings`, `denied then denied → notAllowed`, `nothing saved and unavailable → failed`, `otherwise → refreshed / failed`.
- `a tap that joins a refresh leaving no city name runs the fill-in`.
- `a tap that joins a refresh ending in denied requests access`.
- `a tap that joins a successful refresh with a city returns refreshed and runs one fix`.
Lifecycle: `close disposes the lifecycle listener` (no refresh after close + resume).
Mapping (`location_issue_mapping_test.dart`): the three location failures, plus `TimeoutFailure` and `UnknownFailure` → `unavailable`.

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/features/home/presentation/cubit/location_cubit_test.dart`
Expected: FAIL (`LocationCubit` undefined).

- [ ] **Step 3: Implement** per the spec's seven rules and table, with the entry points above. Hold the in-flight access check as a separate `Future<void>?` (rule 7 waits on it), and the running tap/request futures for dedupe. Map with `issueFrom`. Every emit after an `await` is preceded by `if (isClosed) return;`.

- [ ] **Step 4: Run to verify they pass**

Run: `flutter test && flutter analyze --no-fatal-infos`
Expected: PASS (the cubit is provided but not yet read by any screen).

- [ ] **Step 5: Commit**

```bash
git add lib/features/home lib/main.dart .claude/rules test/features/home
git commit -m "feat(location): add the app-wide LocationCubit" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

### Task 4: Home and splash

**Files:**
- Modify: `lib/features/home/domain/entities/daily_prayer_context.dart` (add `final bool stale`, default `false`)
- Modify: `lib/features/home/domain/usecases/get_daily_prayer_context.dart`
- Modify: `lib/features/home/presentation/cubit/daily_prayer_context_cubit.dart`
- Modify: `lib/features/home/presentation/pages/home_page.dart`, `lib/features/home/presentation/pages/widgets/home_view.dart`, `lib/features/home/presentation/pages/widgets/location_recovery_card.dart`
- Modify: `lib/features/qibla/presentation/pages/qibla_page.dart` (interim, until Task 6): `_buildError` maps the three location failures with `issueFrom(failure)` to one `LocationRecoveryCard(issue:, onAction: () async { final result = await context.read<LocationCubit>().requestAndRefresh(); if (!context.mounted) return; showLocationRequestResult(context, result); context.read<QiblaCubit>().recalibrate(); })`; other failures keep `AppRetryMessage`. Remove `qibla_page.dart`'s now-unused geolocator import in this task. Until Task 6, `recalibrate()` still runs the old stream, which can show a second dialog after a denied tap; that interim behaviour is accepted.
- Modify: `lib/features/splash/pages/splash_page.dart` (remove `_warmHomeCache`, `_warmupSub` and the `initState` comment about `determinePosition()`)
- Create: `lib/features/home/presentation/utils/location_request_feedback.dart` with `void showLocationRequestResult(BuildContext context, LocationRequestResult result)` (SnackBar per the spec mapping; none for `openedSettings`), used by the home card host, Task 4's Qibla card and Task 5's header.
- Create: `lib/features/home/presentation/utils/location_reload.dart` with `bool locationReloadNeeded(Location? previous, Location? current)`: true when `current` is non-null and `previous` is null, or the coordinates or `enCountry` differ (a name-only fill-in does not reload; a first known country does, because the `auto` method changes).
- Modify: `lib/l10n/intl_ar.arb`, `lib/l10n/intl_en.arb` (the same keys and text as the new getters)
- Modify: `lib/core/localization/pending_s.dart` (new getters: `location_tryAgain`, `location_notFoundBody`, `location_updated`, `location_notFound`, `location_accessOff`, `prayer_notUpdatedYet`, `prayer_loadError`)
- Modify: `lib/features/home/home_di.dart` (`GetDailyPrayerContext` no longer takes `locationRepository`)
- Test: `test/features/home/domain/usecases/get_daily_prayer_context_test.dart` (new), `test/features/home/presentation/cubit/daily_prayer_context_cubit_test.dart`, `test/features/home/presentation/pages/widgets/location_recovery_card_test.dart`, `test/features/home/presentation/pages/widgets/home_view_test.dart` (new), `test/features/home/presentation/utils/location_reload_test.dart` (new)

**Interfaces:**
- Consumes: Task 2's `isCurrent`/`cachedDayFor`; Task 3's `LocationCubit`/`LocationState`.
- Produces:
  - `GetDailyPrayerContext({required PrayerTimesRepository prayerTimesRepository, DateTime Function()? now})` and `GetDailyPrayerContextParams({required Location location, required CalculationMethod method, required AsrSchool school})`
  - `DailyPrayerContextCubit.load({required Location location, required CalculationMethod method, required AsrSchool school})` (replaces `fetchDailyPrayerContext`; `Loading` only from `Initial` or `Failed`)
  - `LocationRecoveryCard({required LocationIssue issue, required Future<void> Function() onAction})`

- [ ] **Step 1: Write the failing tests**

`get_daily_prayer_context_test.dart`:
- `current signature yields the getPrayerTimes result only`.
- `stale with a cached day yields stale then fresh` (`emitsInOrder([isA<Right>().having(stale true), isA<Right>().having(stale false)])`).
- `stale with a cached day and a failing fetch yields only the stale value`.
- `stale with no cached day yields the Left`.

`daily_prayer_context_cubit_test.dart` (rewrite all six existing tests for `load`; the fallback value becomes non-const `GetDailyPrayerContextParams(location: Location(latitude: 0, longitude: 0), method: …, school: …)`):
- `load from Initial emits Loading then Loaded`; `load from Initial emits Loading then Failed on Left`; `Failed carries the typed Failure`; `load from Failed emits Loading`; `load from Loaded emits no Loading`; `first stream does not overwrite second result`; `load after close is a no-op`.

`location_reload_test.dart`: `null to a location reloads`, `moved coordinates reload`, `enCountry null to Egypt reloads`, `a name-only fill-in does not reload`, `a null current does not reload`.

`location_recovery_card_test.dart` (delete `renders action label and fires onAction`, which uses the removed `actionLabel`):
- `denied shows Enable`, `blocked and serviceOff show Open settings`, `unavailable shows Try again and the not-found body`, `the button is disabled while onAction runs`.

`home_view_test.dart` pumps `HomeView` (not `HomePage`) with: a real `DailyPrayerContextCubit` over a mocked use case; `MockCubit<LocationState>` for `LocationCubit` with `whenListen(…, initialState: …)`; a real `SettingsCubit` (`HydratedBloc.storage = MemStorage()`); a real `PrayerCountdownCubit` provided with `create:` (so the provider closes it and its periodic timer); `MockCubit<LastRead?>` for `LastReadCubit` (state null); and `sl` registrations for `DailyHadithCubit` (`class _MockHadith extends MockCubit<DailyHadithState> implements DailyHadithCubit`, `state` stubbed to `DailyHadithUnavailable` (its loading state shimmers forever and would block `pumpAndSettle`) and `when(() => hadith.load()).thenAnswer((_) async {})`) and `PrayerNotificationScheduler` (mock with `when(() => scheduler.areNotificationsEnabled()).thenAnswer((_) async => true)`), unregistered in `tearDown`; `registerFallbackValue(GetDailyPrayerContextParams(...))` in `setUpAll`. Reload behaviour is covered by `location_reload_test.dart`, not here:
- `nothing saved and no issue shows HomeSkeleton`.
- `nothing saved and denied shows the card; a resume check that fails keeps it` (whenListen with two `denied` states, no skeleton between).
- `onboarding grant then home: skeleton, not the card, while the first fix runs` (`issue: null`, `saved: null`).
- `saved location with cached times: no skeleton after the first frame` (call `cubit.load(...)` before pumping, `pump()` once, expect `PrayersList`) — Review Focus 1 and 3: seed the use case to yield the cached day immediately and never complete a network call.
- `stale context shows Not updated yet`.
- `a prayer failure shows prayer_loadError, not mushaf_audioErrorHint`.

- `the retry button reloads with the saved location` (first `load` fails; tap retry; `verify(() => usecase(captureAny())).captured.last.location == saved`).

Splash: no test (a deletion a test cannot tell apart); Step 4 checks `grep -n "GetDailyPrayerContext\|_warmHomeCache" lib/features/splash/pages/splash_page.dart` returns nothing.

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/features/home`
Expected: FAIL.

- [ ] **Step 3: Implement**

- `GetDailyPrayerContext` per spec "Prayer cache" (`async*`, at most one stale and one fresh value).
- `HomePage`: create the cubit with `load` when `LocationCubit.state.saved` exists; `BlocListener<LocationCubit, LocationState>` with `listenWhen: (p, c) => locationReloadNeeded(p.saved, c.saved)`; the midnight/after-Isha and method listeners call `load` with the current saved location and skip when nothing is saved (`PrayerCountdownRequestRefresh.silent` is no longer read; `load` decides `Loading` from its own state); `_StripResumeGuard` calls `load` only when something is saved and keeps `requestSync()`. 
- `HomeView`'s card `onAction` awaits `requestAndRefresh()` and calls `showLocationRequestResult` after `context.mounted`.
- `HomeView._refetch` (the retry button and `NotificationHint.onAllow`) calls `load(location: saved, method:, school:)` and is skipped when nothing is saved.
- `HomeView`: nothing-saved branch reads `LocationCubit` through `BlocSelector`; `Initial`/`Loading` → `HomeSkeleton`; stale label as the prayers `AppSectionHeader` trailing. Remove the three location-failure `LocationRecoveryCard`s and the `Geolocator.requestPermission` call from the `Failed` branch (location failures no longer reach it), and the now-unused `core/errors/failure.dart` import; the `geolocator` import stays for `NotificationHint.onOpenSettings`.
- `GetDailyPrayerContext` resolves `resolveCalculationParams(method:, school:, enCountry: location.enCountry)` once and passes the resolved ids to both `isCurrent` and `getPrayerTimes`.
- Splash: delete the whole `initState` override, `_warmHomeCache`, `_warmupSub` (and its `dispose` cancel) and their imports.
- `LocationRecoveryCard`: a `StatefulWidget` with a local `_running` flag that disables the button while `onAction` runs; label per issue (`S.of(context).home_locationCard_enable` for `denied`, `home_locationCard_openSettings` for `blocked`/`serviceOff`, `PendingS.of(context).location_tryAgain` for `unavailable`); body `home_locationCard_body`, or `location_notFoundBody` for `unavailable`.

- [ ] **Step 4: Run to verify they pass**

Run: `flutter test && flutter analyze --no-fatal-infos`
Expected: PASS, including the existing Qibla page tests.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(home): read the saved location, show cached prayer times first" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

### Task 5: Header and onboarding

**Files:**
- Modify: `lib/features/home/presentation/pages/widgets/home_app_bar.dart`
- Modify: `lib/features/onboarding/presentation/pages/onboarding_page.dart`
- Modify: `lib/l10n/intl_ar.arb`, `lib/l10n/intl_en.arb` (the same keys and text as the new getters)
- Modify: `lib/core/localization/pending_s.dart` (new getters `location_update`, used as the city line's semantics label, and `location_yours`)
- Test: `test/features/home/presentation/pages/widgets/home_app_bar_test.dart` (new), `test/features/onboarding/onboarding_page_test.dart`, `test/features/notifications/presentation/alerts_test_harness.dart`

**Interfaces:**
- Consumes: `LocationCubit.requestAndRefresh()`, `LocationCubit.requestAccess()`, `LocationState`.
- Produces: `alertsApp(..., LocationCubit? location)` and `alertsRouterApp(..., LocationCubit? location)` providing, by default, a `class MockLocationCubit extends MockCubit<LocationState> implements LocationCubit` set up with `whenListen(mock, const Stream<LocationState>.empty(), initialState: const LocationState())` and `requestAccess()` stubbed to return `null`.

- [ ] **Step 1: Write the failing tests**

`home_app_bar_test.dart`:
- `shows city and country from LocationCubit`; `no names shows Your location in Arabic and in English` (pump with `locale: 'ar'` then `'en'`) — Review Focus 5; `only a country shows the country`; `Arabic falls back to enCity/enCountry when city/country are empty` (each field prefers the current locale's value, then the other locale's, then the fallback).
- `the icon shows for denied, blocked and serviceOff, not for unavailable or none`.
- `the icon shows and rotates while a tap runs, even with no issue` (`find.byType(RotationTransition)` while the `Completer` is pending; complete it before the test ends so the repeating animation stops).
- `each LocationRequestResult shows its SnackBar; openedSettings shows none`.
- `a filled-in name updates the header` (emit a `LocationState` whose `saved` gains a city; the city text appears). The no-reload half is covered by Task 4's `location_reload_test.dart`.
- `the city line has the Update location semantics label`.

`onboarding_page_test.dart`:
- `Enable on the location step calls requestAccess` (`verify(() => location.requestAccess()).called(1)`).
- `Not now on the location step requests nothing` (`verifyNever(() => location.requestAccess())`) — Review Focus 2 (pair with Task 4's card test).
- Existing tests keep passing with the harness's default `LocationCubit`.

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/features/home test/features/onboarding`
Expected: FAIL.

- [ ] **Step 3: Implement**

- `HomeAppBar`: keeps its `dailyPrayerContext` parameter for the Hijri date; becomes a `StatefulWidget` with `SingleTickerProviderStateMixin` and `bool _tapping`; reads `LocationState` with `BlocSelector`; `PrettierTap` + `Semantics(label: PendingS.of(context).location_update)`; `HugeIcons.strokeRoundedRefresh` after the city inside a `RotationTransition` driven by a repeating `AnimationController` while `_tapping`; `showLocationRequestResult` after `context.mounted`.
- Onboarding: in `_onPrimary`'s `case _locationStep:`, `await context.read<LocationCubit>().requestAccess();` replaces the `try { await Geolocator.requestPermission(); } catch (_) {}` (the cubit never throws); drop the `geolocator` import.

- [ ] **Step 4: Run to verify they pass**

Run: `flutter test && flutter analyze --no-fatal-infos`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add lib test
git commit -m "feat(location): tap the header city to update it; onboarding requests through LocationCubit" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```

### Task 6: Qibla and cleanup

**Files:**
- Modify: `lib/features/qibla/presentation/cubit/qibla_cubit.dart`, `qibla_state.dart`
- Modify: `lib/features/qibla/presentation/pages/qibla_page.dart`
- Modify: `lib/features/qibla/qibla_di.dart`, `lib/config/router/app_router.dart` (route `create`)
- Delete: `lib/features/home/domain/usecases/get_current_location.dart`
- Modify: `lib/features/home/domain/repositories/location_repository.dart`, `lib/features/home/data/repositories/location_repository_impl.dart`, `lib/features/home/data/datasources/remote/location_remote_data_source.dart` (remove the stream and `determinePosition`)
- Modify: `.claude/rules/feature-widgets.md` (exception: Qibla uses home's `LocationRecoveryCard`, `LocationCubit` and `showLocationRequestResult`; also add a `home` entry to its "Presentation utils" list: `location_issue_mapping.dart`, `location_request_feedback.dart`, `location_reload.dart`)
- Test: `test/features/qibla/presentation/cubit/qibla_cubit_test.dart`, `test/features/qibla/presentation/pages/qibla_page_test.dart`, `test/features/qibla/presentation/pages/qibla_page_loaded_test.dart`, `test/features/qibla/qibla_di_test.dart`, `test/features/home/data/repositories/location_repository_impl_test.dart`

**Interfaces:**
- Consumes: `LocationCubit`, `LocationState`, `LocationRecoveryCard(issue:, onAction:)`.
- Produces: `QiblaCubit({required GetQiblaDirection getQiblaDirection, required GetMagneticDeclination getMagneticDeclination, required WatchCompassHeading watchCompassHeading, DateTime Function()? now, bool? rawHeadingIsTrue, Duration sensorTimeout = const Duration(seconds: 4)})`, `Future<void> setLocation(Location location)` (emits `QiblaLoading` only on the first call), `Future<void> recalibrate()` (resets `hasCompass` to true and restarts the compass; a no-op before any location is set). `QiblaError` is removed: its only emitters were the location stream (`qibla_cubit.dart:57,60`).

- [ ] **Step 1: Write the failing tests**

`qibla_cubit_test.dart` (move every test that starts with `c.start()` to `c.setLocation(loc)`, and replace the location-stream tests):
- `setLocation starts the compass and emits Loaded`; `a second setLocation with a near-identical bearing keeps the compass subscription` (port of the existing test); `recalibrate restarts the compass and does not touch location`.

`qibla_page_test.dart` and `qibla_page_loaded_test.dart`: every test provides a `MockCubit<LocationState>` (initial state `LocationState(saved: Location(latitude: 21.4, longitude: 39.8))` unless the test says otherwise); delete `an unexpected failure shows its message and retries`.
`qibla_page_test.dart` new tests:
- `nothing saved and no issue shows QiblaSkeleton`; `nothing saved and denied shows the card; its action calls requestAndRefresh`; `a saved change calls setLocation` (including null → a location while the card shows).

`qibla_di_test.dart`: resolves `QiblaCubit` with no `LocationRepository` registered.
`location_repository_impl_test.dart`: delete the four stream tests.

- [ ] **Step 2: Run to verify they fail**

Run: `flutter test test/features/qibla`
Expected: FAIL.

- [ ] **Step 3: Implement**

Route: `create: (context) { final c = sl<QiblaCubit>(); final saved = context.read<LocationCubit>().state.saved; if (saved != null) c.setLocation(saved); return c; }`. `QiblaPage`: `BlocListener<LocationCubit, LocationState>` (`listenWhen` on `saved`) calls `setLocation`; nothing-saved branch mirrors home's rule, and the card's `onAction` awaits `requestAndRefresh()` then calls `showLocationRequestResult` after `context.mounted`; remove `AppLifecycleListener`, `retryIfFailed`, `_buildError`, and the now-unused imports (`core/errors/failure.dart`, `app_retry_message.dart`, `location_issue_mapping.dart`).

- [ ] **Step 4: Run the full verification**

Run: `dart format $(git diff --name-only --diff-filter=d main -- '*.dart') && flutter analyze --no-fatal-infos && flutter test`
Expected: no format changes left, no analyzer issues, all tests pass. `grep -rn "getCurrentLocation\|determinePosition\|requestPermission" lib --include=*.dart | grep -v location_remote_data_source.dart | grep -v prayer_notification_scheduler` returns nothing.

- [ ] **Step 5: Commit**

```bash
git add lib test .claude/rules/feature-widgets.md
git commit -m "refactor(qibla): read the saved location from LocationCubit; remove the location stream" -m "Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>"
```
