---
description: GoRouter conventions — path constants, the four tabs, transitions, params via state.extra, where cubits are provided
paths: ["lib/config/router/*.dart", "lib/features/**/presentation/**/*.dart", "lib/main.dart"]
---

# Routing & Navigation

GoRouter, built once in `main.dart` by `createRouter(initialLocation:)` (`lib/config/router/app_routes.dart`). `app_router.dart` holds only the paths, so a page can import it without importing every other page.

## Path constants
- Every path is a `static const …Path` on `AppRouter` (`AppRouter.mushafPath`). Never inline a path string in a `GoRoute`, `context.push` or `context.go`.
- camelCase paths (`/surahList`, `/prayerStrip`) to match the existing ones.

## Tabs and root routes
- `StatefulShellRoute.indexedStack` with `AppShell` (`app_shell.dart`) and four branches in this order: اليوم (`homePath`), المصحف (`surahListPath`), الأذكار (`adhkarPath`), الحديث (`booksPath`). The shell draws `Sections` (a bar at the bottom, or at the side from `AppSpace.wide`) and `MiniPlayer`.
- A page that belongs to a tab is a route in that branch and keeps the bar. A page read or used at full height (mushaf, hadith, kitab, adhkar reading and session, city, search) is a root route outside the shell. `RecitersPage` has three routes: `settingsRecitersPath` and `recitationsRecitersPath` in their tabs, and `recitersPath` at the root for the full player, with `docked: true` because it has no shell to show the mini player.
- Back on the first page of a tab other than اليوم goes to اليوم: the `PopScope` around the shell in `app_shell.dart` does it, also for Android's predictive back. A second tap on the open tab scrolls it up, then returns to its first page.

## Transitions
- Every route uses a `pageBuilder`, never a bare `builder:`. Use `_fadePage(builder: …)`, or `_dockedPage((context, state) => …)` for a root route that needs the mini player (it wraps the page in `WithMiniPlayer`).
- Both are the same 200 ms `easeInOut` fade. Don't add a per-route timing; change the helper to change every screen. Only onboarding keeps its own `GoTransitions.fade` (450 ms).
- `test/config/router/app_router_test.dart` pins this: two `GoTransitions` uses, every other route through the helpers, the order of the tabs, and the mushaf route's two cubits.

## Startup and notification taps
- There is no splash route: `AppStart` shows `SplashPage` before the router exists, then the app opens on `homePath`, or `onboardingPath` on a first run.
- `now_playing_route.dart`: `listenNowPlaying` (wired once in `main.dart`) calls `openNowPlaying`. With no reader on the stack it pushes `AppRouter.mushafPath` with `MushafArgs.nowPlaying`; with one, it pops the routes above the reader and fires `nowPlayingResume`, which `MushafPage` answers by closing the open ayah or the choice of a passage and following again. A sheet that refuses to close (a video being prepared) stays and asks its own question.
- `alert_route.dart`: `openAlert(router, AlertDestination)` opens today, the times or the alert status page from a prayer alert.

## Params via `state.extra`
- Pass a primitive, an entity, an args object or a record in `extra`, never path or query params:
  - `state.extra as String` (ahadith: the book slug), `as DateTime?` (times), `as AdhkarCategoryId`.
  - `KitabArgs`, `AdhkarReadingArgs`, `AdhkarSessionArgs`, `HadithArgs.from(state.extra)`, `MatchingAyatArgs`, `MatchingHadithArgs`: args live in the feature's `presentation/utils/`.
  - mushaf takes a `MushafArgs` (it carries `origin`) or a bare page `int`, normalised by `_mushafArgsFrom`; follow that pattern when a route accepts more than one shape, with a safe default.

## Where cubits are provided
- **App-wide** cubits come from `AppScope` in `main.dart` (list in `architecture.md`); read them anywhere with `context.read`. Never provide one again in a route or page.
- **Route-scoped** cubits (factories) are created in the route's builder with `BlocProvider(create: (_) => sl<…>()..load())` or a scope helper (`_calendarScope`, `_storageScope`, `_mushafScope`, `SearchScope`). They close when the route pops.
- A lazy-singleton cubit handed to a screen uses `BlocProvider.value(value: sl<…>())`, never `create`: `create` closes the shared instance when the route pops (`HadithScope`, `SearchScope`).

## Navigation calls
| Want to | Use |
|---|---|
| Open a screen on the stack | `context.push(AppRouter.fooPath, extra: …)` |
| Replace the location | `context.go(AppRouter.fooPath)` |
| Close and return a value | `context.pop(result)` |
| Open an ayah, page, surah or hadith from a result | `openAyah`, `openPage`, `openSurah`, `openHadith` (`search_routes.dart`) |
| Open a page inside a tab from a root page | `openHadithContents`, `openSavedHadith` (`hadith_routes.dart`): they pop the root pages first |

- Never `Navigator.of(context).push(MaterialPageRoute(…))`: it bypasses GoRouter. `Navigator.pop`/`maybePop` to close a sheet or dialog is fine.
- Navigate from callbacks or `BlocListener.listener`, never from a `builder` (see `state-management-patterns.md`).

## Adding a route
1. Add the `…Path` constant to `AppRouter`.
2. Add the `GoRoute` in `app_routes.dart`, in a tab's branch or at the root, with `_fadePage` or `_dockedPage`.
3. Read params with a typed `state.extra` cast.
4. Provide the screen's cubits in the builder.
