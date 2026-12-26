---
description: Localization rules — PendingS, both ARB files, Arabic wording, RTL-safe layout
paths: ["lib/**/*.dart", "lib/l10n/*.arb"]
---

# Localization

- Arabic and English. Arabic is primary; every layout must work in RTL.
- **`PendingS`** (`core/localization/pending_s.dart`) holds the app's strings: `PendingS.of(context).area_name`. It exists because only the flutter_intl IDE extension regenerates `lib/generated/`; never run `intl_utils:generate` by hand and never edit `lib/generated/`.
- **A new string goes in three places, word for word the same**: a getter or method on `PendingS` (`String get area_name => _ar ? '…' : '…';`, with parameters as `String area_name(String count)`), `lib/l10n/intl_ar.arb` and `lib/l10n/intl_en.arb`. Write each language as one plain string literal: `test/core/localization/pending_s_test.dart` reads them from the source and fails when they differ. A string nothing uses is removed from all three.
- **`S`** (`generated/l10n.dart`) still serves the older keys that `PendingS` does not have, such as `S.of(context).makkiyya` and the calculation methods. Don't add new keys that only `S` can reach.
- **In `build` and callbacks use `.of(context)`**, which rebuilds on a language switch even inside a `const` page. `PendingS.current` is only for code with no `BuildContext` (cubits, repositories, `failure.dart`); `PendingS.forLanguage(code)` is for text that must stay in one language (the share card is always Arabic). Never store a string in `initState`; use a getter.

## Counts, dates and prayer names
- Counted nouns: `Counted.ayah.of(context, n)` (`counted.dart`; `surah`, `page`, `dhikr`, `hadith`, `day`, `minute`…). Never write a plural by hand.
- Weekdays, dates and Hijri dates: `DayWording.of(context)` (`day_wording.dart`).
- Prayer names, clock times and remaining time: `PrayerWording.of(context, use24Hour:)` (`core/prayer/prayer_wording.dart`), so the app, the alerts and the pinned strip say the same words.
- Numbers shown in Arabic use Arabic-Indic digits: `toIndicNumerals` / `toLocalized` (see `core-utilities.md`).

## Wording
- Name the thing (`حفظ`, `إعادة المحاولة`); don't address the reader in the second person or with a gendered verb.
- An error says what happened and what to do next. Say the fact once, short.

## Placement of `.localized()` / `.color` extensions
- Anything that touches `PendingS`, `S` or `Color` is presentation code. Put enum extensions in `features/<feature>/presentation/utils/` (`enum_localization.dart`, `settings_labels.dart`, `fasil_colors.dart`), never in `domain/`.

## RTL
- Use `PositionedDirectional`, `EdgeInsetsDirectional`, `AlignmentDirectional` and `BorderRadiusDirectional`, never left/right. The mushaf page is the exception: its art and page order are right to left in both languages.
- Directional icons mirror by themselves (see `icons.md`).
