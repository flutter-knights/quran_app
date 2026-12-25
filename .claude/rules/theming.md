---
description: Theming — themes, semantic colours, reading papers, typography, spacing and motion
paths: ["lib/**/*.dart"]
---

# Theming (`lib/config/theme/`)

- **Themes.** `AppThemeChoice` (`core/constants/app_theme_choice.dart`: `automatic`, `light`, `dark`, `sepia`) is picked in Settings. `AppThemeChoiceX` (`app_theme.dart`) turns it into `mode`, `light` and `look(brightness)`; `main.dart` passes them to `MaterialApp`. There are three looks (`AppLook`: `light`, `dark`, `sepia`), each built once by `furqanTheme(FurqanColors)`. A component theme goes in `app_theme.dart`.
- **Colours.** Read them with **`context.furqan`** (`theme_context.dart`), a `FurqanColors` of semantic tokens: `page`, `raised`, `sunken`, `ink`, `ink2`, `ink3`, `line`, `lineStrong`, `solid`/`onSolid`, `wash`/`onWash`, `met`/`onMet`, `now`/`nowText`/`nowSoft`, `ok`/`okSoft`, `warn`/`warnSoft`, `bad`/`onBad`/`badSoft`, `wird`, `hifz`, `muraja` with their `on…` pair, `focus`, `skeleton`, `scrim`. `context.colorScheme` maps to the same tokens (`furqanScheme`) for Material widgets.
- **Hex literals live only in `config/theme/`**: `primitives.dart` (the raw colour families), `semantic_colors.dart` and `paper_colors.dart`. Never write `Color(0x…)` in a widget, and never use a primitive where a token exists. A new token needs a value in all three looks.
- **Meaning of colour.** `now` (red) marks only what is happening now, at most once per screen: the point of the day on the line, the ayah being recited, the count in progress. Errors and destructive actions use `bad`. The فواصل colours come from `FasilSlot.color(c)` / `.onColor(c)` (`bookmarks/presentation/utils/fasil_colors.dart`).
- **Depth.** Planes differ by tone (`page`, `raised`, `sunken`), with no shadows on the page. Rows are split by `RowDivider`, not wrapped in cards.
- **Mushaf colours** follow the reading paper, not the app theme: `MushafPaper.resolve(look)` turns `automatic` into a real paper, and `.colors` gives its `PaperColors` (`background`, `ink`, `accent`, `played`, `selected`, `note`, `controls`). Controls drawn on a paper use its `controls`, never `context.furqan`.
- **Typography.** Write text with `AppText(data, role: TextRole.x)`; it owns the family, size, weight, colour and largest scale. `AppType.x` (`app_type.dart`) gives the same `TextStyle` where a widget or painter needs one, adjusted with `.weight()`, `.scaled()` and `.tabular` (`AppTypeX`).
  - **Kufam** (`AppType.names`): `name`, `display`, `title`, `screenTitle`, `heading`.
  - **Fustat** (`AppType.interface`, the theme default): `count`, `number`, `row`, `body`, `label`, `caption`, `tab`.
  - **Scheherazade New** (`AppType.naskh`): `dhikr`, `hadith`, `snippet`. Quran is page art (`MushafLines`), not typeset text; only lists of results typeset an ayah.
  - Never write `TextStyle(`, `fontFamily:`, `fontSize:`, `fontWeight:` or `Theme.of(context).textTheme` in a feature: `test/config/theme/typography_ratchet_test.dart` fails when a count rises. Lower its baseline when you remove some.
  - Fonts are bundled in `assets/fonts/` and declared in `pubspec.yaml`, never fetched at runtime. A new font needs its licence in `assets/licenses/` and `config/app_licences.dart`.
- **Spacing and shape.** `AppSpace` (`s1`–`s8`, `gutter`, `target` 48, `wide` 600, `contentWidth` 640) and `AppRadius` (`r1`–`r4`), both in `app_space.dart`.
- **Motion.** `context.motion.press/change/open/close/page` with `AppMotion.standard/enter/exit`; every duration is zero when the phone asks for less motion, so don't write a bare `Duration` for an animation.
- **Large text.** The app follows the system size up to 200%. Every screen must hold at 200% on a 360 px phone; `context.largeText` (over 130%) switches a row to a stacked layout. `context.lowScreen` (under 500 px high, a phone on its side) folds what is fixed above and below the content; the mini player takes another 88 px there.
