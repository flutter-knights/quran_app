---
description: Core utilities, helpers, constants, and base classes — always reuse before writing new ones
paths: ["lib/**/*.dart"]
---

# Core Utilities & Infrastructure

Check here before writing a helper. Keep these free of widgets and feature imports.

## Helper functions (`core/helper functions/`, with a space; imported as `helper%20functions`)
- **`normalizeArabic(String)`** (`arabic_normalizer.dart`): strips diacritics and folds letter variants for Quran search; apply it to both the query and the index. Pure Dart, safe in domain.
- **`AhadithHelpers`** (`ahadith_helpers.dart`): `isArabic(text)`. Hadith search has its own normalizer, `hadithSearchKey` in `lib/features/ahadith/domain/services/`, kept separate on purpose.
- **`roundCoordinate(double)`** (`coordinate_helpers.dart`): rounds a latitude or longitude to 2 decimals (about 1 km); apply it to coordinates before they leave the device for a third-party API.
- **`surahHasBasmala(surah)`** (`basmala_helpers.dart`): true for every surah except 1 and 9. **`verseWithoutBasmala(surah, ayah)`** (same file): the `quran` package's verse (`quran-1.4.1/`, simple script) without the basmala it puts before ayah 1, for the search index and the adhkar passages. An ayah copied or shared uses `uthmaniText`.
- **`String.toIndicNumerals(localeCode)`** (`numeral_helpers.dart`) and **`Object.toLocalized(context)`** (`locale_helpers.dart`): ASCII → Arabic-Indic digits when the locale is Arabic. Never hand-roll the digit map again. **`toAsciiDigits(String)`** folds Arabic-Indic digits back before parsing user input.
- **`context.isArabic`**, **`context.langCode`**, **`joined(context, parts)`** (joins the non-null parts with «، » or ", "), **`surahDisplayName(context, surah)`** (`locale_helpers.dart`).
- **`String.clockTime()`** (`HH:mm`, throws on anything else), **`String.utcOffset()`** (minutes, null without an offset), **`String.gregorianDate()`** (`time_helpers.dart`): parsing of the prayer times API.

## Localization and prayer (`core/localization/`, `core/prayer/`)
- **`PendingS`**, **`Counted`**, **`DayWording`**: strings, counted nouns and dates, see `localization.md`.
- **`PrayerMoment.at(now, timings, tomorrow:)`** (`prayer_moment.dart`): where the day stands (`current, lead, last, next, nextAt, remaining, nextIsTomorrow, endsAt, changesAt, untilChange, progress, dayFraction`). Never work out the next prayer by hand. Also `prayersOn` (Dhuhr anchors the day: a Maghrib or Isha more than six hours before it is past midnight, and in a polar night all may share noon) and `prayerTimeOn`. `StripMoment.kt` follows the same rule: change both.
- **`PrayerWording`** (`prayer_wording.dart`): the one place that words prayers (`name`, `nameOn` (Friday's Dhuhr is الجمعة), `clock`, `time`, `span`, `names`, `before`, `after`, `big`, `phrase`, `followUp`, `shortPhrase`).

## Constants (`core/constants/`)
- **`AssetsDir`**: `iconsDir`, `licence`, `jsonDir`, `mushafPage(page)`, `mushafPageAccent(page)`. Never hardcode an `assets/` path.
- **`AppThemeChoice`**, **`MushafPaper`**, **`MushafReadingMode`**, **`LeafTapAction`**, **`PrayerName`**, **`prayersList`**, **`CalculationMethod`** and **`AsrSchool`**, **`HadithPagination.hadithCount(slug)`**, **`kPageLimit`**.

## Base classes
- **`UseCase<T, P>`** (`core/usecases/usecase.dart`): `Future<T> call(P params)`. **`StreamUseCase<T, Params>`** (`stream_usecase.dart`) for streams. **`NoParams`** for parameterless calls.
- **`Failure`** (`core/errors/failure.dart`) and its subclasses; `Failure.fromException(e)`.
- **`DioErrorHandler.handle`**, **`GeolocatorErrorHandler.handle`** (`core/utils/`): exception → `Failure`.

## Services (`core/utils/`, `core/notifications/`)
- **`uthmaniText(surah, ayah)`** (`uthmani_text.dart`): the ayah as text for copying and sharing, from the Tanzil file `assets/quran/uthmani.txt`. For several ayat call `loadUthmaniText()` once and use the function it returns. The licence forbids changing the text and asks for credit, which the About page and `config/app_licences.dart` give.
- **`ScreenWake`** (`screen_wake.dart`): `hold(owner, on:)` keeps the screen on through `wakelock_plus` while any owner holds it; `set(on)` is the raw switch. Neither throws.
- **`calculationMethodForCountry`** and **`ownMethodOf`** (`calculation_method_for_country.dart`): the prayer method a country uses.
- **`PrayerNotificationScheduler`** (`core/notifications/`): `init()` runs when `AppScope` starts; on iOS `scheduleAlerts` schedules the per-prayer adhans and reminders planned by `planIosAlerts` (`features/notifications/data/services/ios_alert_plan.dart`, pure and tested) and returns the last adhan time. Android scheduling is native.
  - Known exception to "no feature imports": the scheduler imports entities and the iOS planner from `home` and `notifications`. Don't add more.
