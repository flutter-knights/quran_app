# Location: saved location first, silent refresh, permission only on tap

**Date:** 2026-12-12
**Branch:** `feature/location-cache-first`
**Status:** draft for review. The owner chose the app-wide `LocationCubit` (architecture option 3) and delegated the rest (see "Decisions").

Terms follow [`GLOSSARY.md`](../../../GLOSSARY.md): the **saved location**, a **location refresh** (never asks), a **location access request** (the only action that may show the permission dialog) and a **location issue**.

## Problem

The app shows the location permission dialog in onboarding and again on home, and again on launches after a one-time grant expires. When the first city lookup fails, no location is saved until a lookup succeeds; until then every launch shows the home skeleton while the app waits up to 15 s for GPS. A change of location or calculation method deletes the cached prayer times before the new ones are downloaded, so offline the app has none. Prayer times, adhan alerts and Qibla all depend on the location.

## Current behaviour (`main` at 1aa79fa8)

- `LocationRepository.getCurrentLocation()` (`location_repository_impl.dart`) is a stream that yields the saved location, then calls `determinePosition()`. That calls `Geolocator.requestPermission()` whenever permission is `denied` (`location_remote_data_source.dart:23`), so any run of the stream can show the dialog.
- The stream runs when home opens (`home_page.dart:24`), on every resume (`_StripResumeGuard`, `home_page.dart:138`), in the splash warm-up for returning users (`splash_page.dart:61`, at the same time as home), and when Qibla opens (`QiblaCubit.start`).
- Onboarding's "Enable" requests permission (`onboarding_page.dart:76`) but saves no location. "Not now" leaves permission `denied`, so home shows the dialog right away. Android's "Only this time" and iOS's "Allow Once" expire, so the dialog returns on every launch.
- A fresh fix is saved only when the user has moved ≥ 20 km *and* the **city lookup** succeeds: two Nominatim reverse-geocode calls, one for Arabic names and one for English. On a `DioException` the bare coordinates are yielded but not saved (`location_repository_impl.dart:34`). An earlier saved location stays. If this happens on the first fix, nothing is saved until a lookup succeeds, and until then every launch waits up to 15 s for GPS. `LocationModel.fromJson` reads `json['address']` without a null check, so a Nominatim `{"error": …}` reply throws a non-Dio error.
- **Prayer signature:** `buildPrayerConfigSignature` (`prayer_config_signature.dart`) joins the coordinates rounded to 0.1°, the resolved aladhan method id and the Asr school. `PrayerConfigSignatureStore` keeps the last one in the Hive box `prayerConfig`. The prayer cache holds days for one signature at a time. `PrayerTimesRepositoryImpl.getPrayerTimes` clears the cache when the signature changes, *before* the remote fetch (`prayer_times_repository_impl.dart:39`). Offline, that deletes working data and home shows an error. `preCacheMonth`, called by `PreCachePrayerTimes` after home loads, fetches the current and next month when they are not cached.
- The `auto` calculation method is resolved from the location's `enCountry` (`resolveCalculationParams` → `calculationMethodForCountry`); an unknown or null country gives MWL (Muslim World League).
- `AlertsSyncCubit.requestSync()` reschedules the adhan alerts and the prayer strip (the pinned notification-bar row of today's prayer times) from the cached prayer days. Home calls it each time its daily prayer context loads.
- The home error card uses `mushaf_audioErrorHint`, a key owned by the mushaf audio player whose text is a generic connectivity hint.

## Goals

1. **Read and refresh are separate.** Every consumer reads the saved location. A refresh never requests permission. On a failed check or fix (permission missing, location services off, timeout), the saved location is unchanged.
2. **Permission is requested only from explicit taps:** onboarding "Enable", the home recovery card, the header city line, and the Qibla recovery card. "Not now" requests nothing.
3. **Onboarding saves a location** right after access is granted, so home opens with data.
4. **Coordinates are saved even when the city lookup fails**, for any reason. After a move of 20 km or more with a failed lookup, the new coordinates replace the old ones, the city name is cleared, and the country is kept. A later refresh fills in the name.
5. **One refresh in flight, rate-limited.** Refresh at launch. On resume:
   - always, while the last refresh ended with the issue `denied`, `blocked` or `serviceOff`;
   - at most every 5 min while it ended with `unavailable`;
   - at most every 30 min after a success.

   A tap bypasses these limits.
6. **The prayer cache is replaced only after new prayer times arrive.** Until then the app shows the cached times and marks them as not updated.
7. **Home shows the skeleton only while there is nothing to show:** no saved location yet, or no cached prayer times at all. With cached times, no skeleton shows beyond the first frame.
8. **Header cue:** the city line in the home header is tappable. It shows a small icon when the last refresh ended with the issue `denied`, `blocked` or `serviceOff`, and the same icon rotates while a tap runs.

## Non-goals

- Choosing a city by hand, or keeping more than one saved location.
- Refreshing while the app is closed (no WorkManager, no background location permission).
- Changing alert scheduling, the native prayer strip, the calculation-method mapping, the Nominatim provider, or the 20 km threshold.

## Anti-goals

- Any permission dialog the user did not tap for.
- Losing the saved location or cached prayer times on upgrade, offline, or after a failed refresh.
- Home or Qibla waiting on GPS or the network when a location and prayer times are saved.

## Alternatives considered

### Location architecture

1. **Patch in place.** Keep the stream; stop it requesting permission; save coordinates when the city lookup fails; drop the splash warm-up. Rejected because home and Qibla would each still start their own fix, and the issue behind the header icon would have to be threaded through `DailyPrayerContextState` and `QiblaState` separately.
2. **Split the repository; each screen listens.** Rejected because the triggers (launch, resume, taps), the rate limits and the current issue would have no owner: home and Qibla would each re-implement the resume listener, the in-flight join and the issue mapping.
3. **Split the repository plus one app-wide `LocationCubit`** (chosen). One owner for triggers, rate limits, the saved location and the issue. `.claude/rules/architecture.md` allows an app-wide singleton when two screens need the same instance, as home and Qibla do.

### Prayer cache on a signature change

1. **Clear only once online.** Rejected: a slow or captive network still clears before the fetch fails.
2. **Key cached days by signature, so both sets coexist.** Rejected for now: it needs a Hive model change and a cleanup policy, while replace-after-success fixes the data loss with no schema change.
3. **Replace after success, show cached until then** (chosen).

## Design

### Location domain (`lib/features/home/domain/`)

The prayer-side domain changes are under Prayer cache below.

```dart
abstract class LocationRepository {
  Location? getSaved();
  Future<Either<Failure, Unit>> checkAccess();
  Future<Either<Failure, Location>> refresh({bool allowNameFillIn = false});
  Future<Either<Failure, Unit>> requestAccess();
  Future<Either<Failure, Unit>> openSettingsFor(LocationIssue issue);
}
```

- `checkAccess()` checks the permission and the location service without prompting, and returns `Right(unit)` or the matching `Left`. It is fast (no fix, no network).
- `refresh()` runs the same check, gets a fix, applies the save rule, and returns the saved location as `getSaved()` reads it back (including a carried country and cleared names after a failed lookup): a plain `Location`, not the raw fix or a `LocationModel`. It returns `Left` with:
  - `LocationPermissionDeniedFailure`, `LocationPermissionDeniedForeverFailure` or `LocationServiceDisabledFailure`;
  - `TimeoutFailure` (GPS timeout, via `GeolocatorErrorHandler`);
  - `CacheFailure` (the save failed).

  A `Left` never changes the saved location.
- `allowNameFillIn` lets the save rule run a name fill-in. The cubit owns when that is allowed (see `LocationCubit`); the repository decides only whether one applies.
- `requestAccess()` requests permission whenever the permission is `denied`, whatever the location service state. On Android the dialog then shows even with location services off; on iOS the system may show its own Location Services alert instead. It resolves with the result, after the dialog closes when one shows: `Right(unit)` when access is granted and the service is on, otherwise the matching `Left` (`serviceOff` after a grant with the service off). It gets no fix.
- `openSettingsFor(issue)` opens the app's settings for `blocked` and the location settings for `serviceOff`; any other issue is a no-op. A platform exception becomes a `Left`.
- `LocationIssue` (enum): `denied`, `blocked`, `serviceOff`, `unavailable`.
- `Location` becomes `Equatable`.
- Use cases: `GetSavedLocation`, `CheckLocationAccess`, `RefreshLocation`, `RequestLocationAccess`, `OpenLocationSettingsFor`. `GetCurrentLocationUseCase` is removed.
- `GetDailyPrayerContext` takes `location`, `method` and `school` and stays a stream (see Prayer cache). It no longer depends on `LocationRepository`.

### Location data (`lib/features/home/data/`)

- `LocationRemoteDataSource` (`lib/features/home/data/datasources/remote/location_remote_data_source.dart`) replaces `determinePosition()` with:
  - `checkAccess()`: checks the location service and `checkPermission`, never requests, and throws the app's location exceptions.
  - `requestAccess()`: calls `requestPermission`, then the same checks.
  - `getPosition()`: the existing 15 s `getCurrentPosition` call with the last-known fallback; geolocator's own `LocationServiceDisabledException` and `PermissionDeniedException`, thrown during a fix, become the app's exceptions.
  - `openAppSettings()` / `openLocationSettings()`: open the matching system settings screen.
  - `reverseGeocode(latitude, longitude)`: the city lookup, replacing `getCurrentLocation(Position)` so saved coordinates can be looked up (the old stream, kept until task 6, calls it in tasks 1–5); it keeps `roundCoordinate`, and each of its two calls sets an 8 s `receiveTimeout` through `Options` (the shared 10 s connect timeout still applies).
  - With these limits every refresh ends on its own (under a minute), so no outer timeout is needed and no work is abandoned midway.
- `LocationLocalDataSource.cache` wraps the Hive write and throws `CacheException` on failure, which the repository maps to `CacheFailure`.
- **Save rule** in `LocationRepositoryImpl.refresh()` (`lib/features/home/data/repositories/location_repository_impl.dart`), after a fix:
  - Nothing saved, or moved ≥ 20 km: run the city lookup. On success, save the full location; in both branches, a reply with no country (null or empty) keeps the previous saved country. On *any* lookup error (Dio, a malformed or error reply, a parse error), save the new coordinates with `city`/`enCity` null and the previous saved `country`/`enCountry` (null if nothing was saved). Without the carried country, a failed lookup would switch an `auto` user from their country's method to MWL. This lookup does not count as a name fill-in.
  - Moved < 20 km and the saved location has no city name (`city` and `enCity` both null or empty): a **name fill-in**, the city lookup on the saved coordinates. It runs only when `allowNameFillIn` is true. On success save the names (and the country, or keep the previous one when the reply has none); on failure change nothing. A lookup that succeeds with no city (Nominatim has none for open sea or remote land) still saves the country. Under `auto`, the method changes when `enCountry` first becomes known. That changes the prayer signature, and the country's times are fetched.
  - Otherwise: change nothing.
- No Hive schema change: `LocationHiveModel` already allows null names.

### Prayer cache (`lib/features/home/data/` and `lib/features/home/domain/`)

- `PrayerTimesRepository` gains two reads that write nothing:
  - `bool isCurrent(Location, {method, school})`: whether the stored signature equals the one these inputs build;
  - `PrayerTimes? cachedDayFor(DateTime now)`: today's cached day, or tomorrow's after Isha, the rule `getPrayerTimes` currently applies.
- Cache writes run one at a time (a serial write chain in `PrayerTimesRepositoryImpl`). A signature change writes the new days first, then removes the old ones, then stores the signature, so a failed write keeps the old days and the old signature. A read during that write may briefly see the new days under the old signature; the next load corrects it.
- **Latest requested signature:** every `getPrayerTimes` call, including one served from the cache, records its signature in memory as the latest requested. Every cache write checks it right before writing and writes nothing when it differs. That covers the signature-change fetch, the month-rollover fetch (`_fetchAndCacheRemote`) and `preCacheMonth`. So a fetch that finishes after a newer request, or after a change back to the stored signature, is dropped.
- `getPrayerTimes` on a signature change:
  1. Fetch the new month.
  2. On success: if the latest-request check passes, replace the cached days with the new list (written before the old ones are removed), *then* store the signature; in both cases return the fetched day (`Right`), uncached when the check failed.
  3. On failure: keep the cache and the old signature and return the `Left`. Because the signature stays old, the next call retries.
- `preCacheMonth` skips when `isCurrent` is false, and its write is guarded by the same check.
- `GetDailyPrayerContext(location, method, school)` stays a stream and yields at most one stale and one fresh value:
  - If `isCurrent` is false and `cachedDayFor(now)` exists, it first yields a context with `stale: true`. Then it calls `getPrayerTimes`: `Right` yields the fresh context, and `Left` yields nothing more.
  - Otherwise it yields the `getPrayerTimes` result only.
- `DailyPrayerContext` gains `bool stale`. `PrayerTimes` is unchanged.

### `LocationCubit` (app-wide, `lib/features/home/presentation/cubit/`)

- Registered with `registerLazySingleton` in `home_di.dart` and provided once in `main.dart`'s `MultiBlocProvider` with `lazy: false`, so the launch refresh starts with the app.
- State: one `Equatable` class `LocationState({Location? saved, LocationIssue? issue})`, starting with `saved: getSaved()`. A `Failure` maps to an issue (`Failure` has no value equality, and `listenWhen` needs one): `LocationPermissionDeniedFailure` → `denied`, `LocationPermissionDeniedForeverFailure` → `blocked`, `LocationServiceDisabledFailure` → `serviceOff`, anything else → `unavailable`.
- `LocationRequestResult` (enum, same folder): `refreshed`, `failed`, `notAllowed`, `openedSettings`.
- Triggers: the constructor (launch) and `AppLifecycleListener(onResume: …)`, as in `ReliabilityCubit`, call the automatic `refresh()`. Taps call `requestAndRefresh()`; onboarding calls `requestAccess()`.

**Rules the cubit keeps:**
1. At most one refresh in flight. Every trigger joins it, and a repeated `requestAccess()` or `requestAndRefresh()` returns the running future.
2. No dialog without a tap. Automatic refreshes never request permission, and `requestAccess()` is the only path to `RequestLocationAccess`.
3. A refresh first runs `CheckLocationAccess`. A pass clears `issue` at once, so a screen with nothing saved shows its skeleton during the fix rather than a stale card. A failure records the issue, and no fix runs.
4. A `Left` never changes `saved`.
5. `issue` follows the latest check. The one exception: a `blocked` that came from an access request survives a check's `denied`, because Android reports `blocked` only after a request. The first check after `openSettingsFor` replaces it.
6. Rate limits (goal 5) and the name fill-in limit live here: a fill-in is allowed on a tap, or when none was tried in the last 6 hours. Timestamps are in memory, so a cold launch always refreshes and may fill in.
7. Before requesting access, `requestAccess()` waits for an in-flight access check, so a check started before the grant cannot overwrite it with `denied`. On a grant it clears `issue` and starts a refresh without awaiting it. It returns `LocationIssue?`, with null meaning granted.

The resume that fires when the permission dialog closes, before or after the result, joins or starts the one refresh under rule 1, so a grant gives one fix.

**`requestAndRefresh()`** first joins an in-flight refresh. If that leaves a location with no city name, it runs one refresh that allows the fill-in. Otherwise it acts on the state:

| State | Action | Result |
|---|---|---|
| issue `blocked` or `serviceOff` | `openSettingsFor(issue)` | `openedSettings` (`failed` if settings cannot open) |
| issue `denied`, or nothing saved | `requestAccess()`; on a grant, await its refresh | grant then `Right`: `refreshed`; grant then `Left`: `failed`; `serviceOff`: open location settings, `openedSettings`; `denied`/`blocked`: `notAllowed`; `unavailable`: `failed` |
| otherwise | refresh allowing the fill-in | `Right`: `refreshed`; `Left`: `failed` |

### Consumers

#### Onboarding

"Enable" awaits `LocationCubit.requestAccess()`, which returns when the dialog closes, as `Geolocator.requestPermission()` does today. Then the wizard moves on, and the fix finishes in the background. "Not now" calls nothing.

#### Splash

Remove `_warmHomeCache` and its subscription.

#### `HomePage`

- `DailyPrayerContextCubit.load(location:, method:, school:)` replaces `fetchDailyPrayerContext`. It keeps the current cancel-previous-subscription behaviour, so the latest call wins. Method and school come from `SettingsCubit` at each call site, as today.
- Calls:
  - at creation, with `LocationCubit.state.saved` when one exists;
  - from a `BlocListener<LocationCubit>` whose `listenWhen` compares `saved`;
  - from the midnight/after-Isha and calculation-method listeners;
  - from `_StripResumeGuard` on resume. That is a Hive read when the signature is current, and a network retry while the stored signature differs from the requested one.
- `_StripResumeGuard` keeps its strip and `requestSync()` work, skips the load when nothing is saved, and no longer touches location.
- A load that starts from `Initial` or `Failed` emits `Loading`; every other load emits no `Loading`. `HomeView._refetch` (the retry button and `NotificationHint.onAllow`) calls `load` with the saved location and the current settings.

#### `HomeView`

- Nothing saved: `HomeSkeleton` while no issue is recorded; otherwise `LocationRecoveryCard(issue:, onAction: requestAndRefresh)`. A refresh whose check fails keeps the issue, so the card does not flicker on resume. While the card's own tap runs, its button is disabled (local state). After a card tap, the SnackBar mapping below applies.
- The card (`lib/features/home/presentation/pages/widgets/location_recovery_card.dart`, which currently takes a label and a callback) takes the issue instead and picks its texts:
  - `denied`: "Enable";
  - `blocked` and `serviceOff`: "Open settings";
  - `unavailable`: "Try again", with a "Couldn't find your location" body.
- Saved: `Initial` and `Loading` show `HomeSkeleton`; `Loaded` shows the prayer content as now.
- When the context is `stale`, the prayers `AppSectionHeader` gets a trailing "Not updated yet" label in `onSurfaceVariant`.
- The prayer-failure card uses a prayer-times message instead of `mushaf_audioErrorHint`.

#### `HomeAppBar`

- Reads the city and the issue from `LocationCubit`, so a filled-in name shows without a prayer reload.
- Name fallbacks: no names (null or empty) shows "Your location"; only a country shows the country.
- The city line is a `PrettierTap` with semantics "Update location" that calls `requestAndRefresh()`. Whether a tap is running is local widget state (`state-management-patterns.md`: ephemeral UI state stays in the widget).
- With the issue `denied`, `blocked` or `serviceOff`, a small refresh icon (HugeIcons) follows the city. While a tap's `requestAndRefresh()` runs, that icon shows, even with no issue, and rotates. No progress bar or spinner is added.
- After the call (header or recovery card), the tap callback awaits the result and, after a `context.mounted` check, shows a SnackBar. `LocationRecoveryCard.onAction` becomes `Future<void> Function()` for this:
  - `refreshed`: "Location updated";
  - `failed`: "Couldn't find your location";
  - `notAllowed`: "Location access is off";
  - `openedSettings`: none.

#### Qibla

- `QiblaCubit` drops `GetCurrentLocationUseCase`. `setLocation(Location)` starts the compass subscription and bearing calculation on the first call and updates the bearing after that.
- The route calls it with `LocationCubit.state.saved` when one exists. A `BlocListener<LocationCubit>` in `QiblaPage` calls it whenever `saved` changes, including from null to a location.
- With nothing saved, `QiblaPage` follows home's rule: `QiblaSkeleton` while no issue is recorded, otherwise `LocationRecoveryCard` with `requestAndRefresh()`.
- Recalibrate restarts the compass only.
- `QiblaError`'s location path, `retryIfFailed` and the page's `AppLifecycleListener` are removed.

#### Alerts

No change. The `requestSync()` call on each loaded context carries a new location's times to the alerts and the strip once they are fetched. While the context is stale, it syncs from the cached days, which belong to the previous location or method (see Risks).

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Nominatim's usage policy (at most 1 request/s, for the whole application, since every install sends the same `User-Agent`) rate-limits the app, so names and `enCountry` stay unknown | The city lookup runs only under the save rule: after a move of ≥ 20 km, as a name fill-in at most every 6 hours, or on a tap. That lowers each device's rate; the app-wide ceiling is an existing limit, accepted. Without names, prayer times, alerts and Qibla still work from the saved coordinates, and the carried country keeps the method. |
| Nominatim also asks for an identifying `User-Agent`; the app sends `quran-app/1.0` | Not mitigated in this work; the header is unchanged. Accepted. |
| First save with no country (the city lookup fails on the first fix) | Method falls back to MWL until a lookup succeeds: a fill-in every 6 hours, or a tap on the city line. The next success switches to the country's method and fetches its times. Accepted. |
| Crossing a border while the city lookup fails keeps the previous country's method | Lasts until the next successful lookup. Accepted. |
| Battery: a GPS fix on launch and on resume | Rate limits in goal 5. A fix only after a passing access check. The 15 s fix limit. |
| Privacy: coordinates stored on the device and sent to Nominatim and aladhan | Unchanged: coordinates stay in Hive. Coordinates leave the device only through `roundCoordinate` (about 1 km), including the new city lookup on saved coordinates. |
| Out-of-date prayer times after a failed fetch for a new location or a new method | Cached times shown with the "Not updated yet" label. Retried on every load (resume, midnight, location change) until the fetch succeeds. |
| Overlapping loads emit out of order | `DailyPrayerContextCubit` keeps cancel-previous (latest wins). The repository writes a fetched month only if its signature is still the latest one requested, and `preCacheMonth` skips when `isCurrent` is false. |
| Permission dialog closing fires a resume, causing a second fix | The resume joins or starts the single in-flight refresh (rule 1), in either platform order. |
| A permission request that never completes (for example the iOS Location Services alert) | The tap or onboarding step that started it waits, as today's onboarding call does; a repeat call returns the same future. Automatic refreshes never wait on it. Accepted. |
| While times are stale after a move, alerts and the strip are scheduled from the previous location's cached days; after a flight across time zones they can be off by hours, since times are wall-clock strings read in the device's zone | The prayers section shows "Not updated yet". The next load with network fetches the new times and resyncs. Without network there are no correct times to schedule; the cached times are scheduled rather than none (1.2.1 cleared the cache and scheduled nothing). Accepted. |
| Android cannot report `blocked` from a check: geolocator_android 5.3.0's `checkPermissionStatus` returns `denied` for a permanently denied permission; only a request returns `deniedForever` | A recorded `blocked` lasts until the first refresh after settings are opened. On a cold launch, the first tap requests, gets `blocked` back with no dialog, and shows "Location access is off"; the next tap opens settings. Accepted. |

## Tasks

Each task leaves `flutter analyze` and `flutter test` green. Dependencies: 3 needs 1; 4 needs 2 and 3; 5 needs 3 and 4; 6 needs 3 and 4.

1. **Location data:** `LocationIssue`, the `Equatable` `Location`, the split remote data source with lookup timeouts, the repository interface (with `checkAccess`) and save rule, and the five use cases. They are added beside the old stream, which is removed in task 6.
2. **Prayer cache:** `isCurrent`, `cachedDayFor`, replace-after-success with the latest-request check, the write lock, and the `preCacheMonth` guard. `GetDailyPrayerContext`'s signature is unchanged here.
3. **`LocationCubit`:** the cubit, state, `LocationRequestResult`, DI, the `main.dart` provider, and the app-wide cubit lists in `.claude/rules/architecture.md` and `.claude/rules/routing-and-navigation.md`.
4. **Home and splash:**
   - `GetDailyPrayerContext(location, method, school)` with the stale value;
   - `DailyPrayerContextCubit.load`, the `HomePage` listeners and the resume reload;
   - the `HomeView` states, using `LocationRecoveryCard` reworked to take a `LocationIssue`, with Qibla's three call sites moved to the new card API in the same task so analyze stays green;
   - the stale label and the prayer error message;
   - the splash warm-up removed.
5. **Header and onboarding:** the tappable city line read from `LocationCubit`, with the icon and SnackBar; onboarding "Enable" calls `requestAccess()`.
6. **Qibla and cleanup:**
   - Qibla on `LocationCubit`, with its dead location paths removed;
   - delete `GetCurrentLocationUseCase`, the stream and `determinePosition`;
   - add to `.claude/rules/feature-widgets.md` the exception that Qibla uses home's `LocationRecoveryCard`;
   - update `.claude/rules/core-widgets.md` / `core-utilities.md` only if they name something that moved.

## Tests (by task)

1. **Location data:**
   - `refresh()` never calls `requestPermission`.
   - Each save-rule branch, including that a malformed Nominatim reply saves the coordinates, that a failed lookup after a move keeps the previous `country`/`enCountry`, and that a reply with no country keeps the previous one, in both branches.
   - A `Left` leaves the saved location untouched.
   - `getPosition()` maps geolocator's exceptions.
   - `requestAccess()` requests even with the service off, and maps each result.
   - A cache write failure gives `CacheFailure`.
   - A name fill-in runs only with `allowNameFillIn`.
   - `openSettingsFor` is a no-op for other issues and maps a platform exception to `Left`.
   - The lookup calls set the 8 s `receiveTimeout`.
2. **Prayer cache:**
   - A signature change with a failing remote keeps the old cache and signature.
   - A success replaces them.
   - An older fetch that finishes last is dropped, including after a change back to the stored signature.
   - A pre-cache or month-rollover fetch that finishes after a signature change writes nothing.
   - Cache writes run one at a time.
   - `preCacheMonth` skips when not current.
   - `isCurrent` and `cachedDayFor` write nothing.
3. **`LocationCubit`:**
   - The in-flight join.
   - Each goal 5 limit, including that a resume with `blocked` or `serviceOff` always refreshes.
   - A passing access check clears the issue before the fix; a granted request clears it at once.
   - A `blocked` from a request survives a refresh's `denied`, except the first refresh after `openSettingsFor`; a `blocked` from a check does not.
   - The fill-in is allowed on a tap and after 6 hours, not otherwise.
   - `requestAccess()` waits for an in-flight check, clears `issue` on a grant, and a repeat call returns the running future.
   - The dialog's resume, before or after the result, gives one fix.
   - A tap that joins a refresh leaving no city name runs the fill-in.
   - `requestAccess()` completes before the fix.
   - Each row of the `requestAndRefresh()` table, and the join of an in-flight refresh.
   - A repeated tap returns the running future.
   - `issue` is set and cleared.
4. **Home and splash:**
   - `GetDailyPrayerContext` yields stale then fresh, and only stale when the fetch fails.
   - No skeleton beyond the first frame with cached times.
   - A skeleton when loading from `Initial` or `Failed`.
   - A recovery card per issue, kept on screen when a resume check fails.
   - Onboarding grant, then home: the skeleton shows, not the card, while the first fix runs.
   - `_refetch` reloads with the saved location; the prayer-failure card shows the prayer-times message.
   - The "Not updated yet" label when stale.
   - A `saved` change reloads.
   - The splash no longer reads location.
   - Upgrade: a saved location, prayer cache and signature from 1.2.1 load with no skeleton beyond the first frame and no refetch.
5. **Header and onboarding:**
   - The icon is shown and hidden by issue, and rotates during a tap.
   - The SnackBar per result.
   - The name fallbacks and the "Update location" semantics label.
   - A tap retries the name fill-in.
   - A name fill-in updates the header without reloading prayer times.
   - Onboarding "Enable" calls `requestAccess()` and a later refresh saves; "Not now" requests nothing.
6. **Qibla and cleanup:**
   - `setLocation` starts, then updates.
   - Null to a location while the card shows.
   - A skeleton while nothing is saved and no issue is recorded; the card stays when a resume check fails.
   - Recalibrate does not touch location.

Existing location, daily-context, Qibla and onboarding tests move to the new interfaces. The onboarding tests get a `LocationCubit` in their providers.

## Left to the builder

- File names and splits inside the layers above.
- The exact HugeIcons refresh icon, sized like the 11 px location glyph, in `onSurfaceVariant`.
- The final wording of new strings, in Arabic and English, in `PendingS`. The English strings quoted above are indicative.

## Decisions (owner delegated: recommended answer taken)

- Rate limits as in goal 5: 30 min after a success, 5 min after `unavailable`, none while `denied`/`blocked`/`serviceOff`, none on cold launch or tap. The timestamps live in memory only; no "last updated" time is stored.
- Offline is not a reason for the header icon: tapping cannot fix it.
- A tap's result is shown in a SnackBar.
- When a new location's or new method's times cannot be fetched, the cached times show with "Not updated yet" rather than an error card.
- iOS "Allow Once" and Android "Only this time" read as `denied` on the next launch, so the header icon shows and a tap requests access again. Accepted.
- New user-facing strings go in `PendingS`, the project's pattern for strings added without the IDE regenerating `lib/generated/`.
- The UI strings "Update location" and "Location updated" are user wording, not the domain term, which stays "location refresh".
