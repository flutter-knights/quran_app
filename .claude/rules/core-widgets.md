---
description: Core widgets catalogue — always check before creating new widgets to prevent duplication
paths: ["lib/**/*.dart"]
---

# Core Widgets (`lib/core/widgets/`)

Before creating ANY widget, check this list. If a match exists, use it. A core widget knows no feature, entity or cubit, and reads colours from the theme.

## Design kit (`core/widgets/design/`)
- **SurfaceCard**: surface card with a soft shadow, light mode only; no border (`child, padding, radius, accentColor, onTap`). The default card for any grouped content.
- **LabelledAccentCard**: uppercase label in an accent colour over body text (`label, body, accentColor`).
- **ArabicQuoteBlock**: `SurfaceCard` with a leading accent and Scheherazade New text (`text, fontSize`). For ayah, hadith and du'a text.
- **AppScreenAppBar**: back chip, centred one-line title with optional eyebrow label, optional trailing action (`title, label, trailing, onBack`). 60 px, taller only for large system text. The standard screen header.
- **AppBarCenterTitle**: small uppercase label over the title (`label, title`).
- **IconChip**: 38×38 app-bar icon button (`icon, onPressed, size, iconSize`).
- **AppSectionHeader**: accent bar + uppercase label + optional trailing (`label, trailing`).
- **AppSegmentedSelector\<T\>**: compact segmented control over `SegmentOption<T>(value, label)` (`options, selected, onChanged, expand, enabled`). Each segment is a ≥48-high tap target (the track and pill keep their size, centred in it) announced as a selectable button; `enabled: false` dims it to 38% and ignores taps.
- **AppStatusBadge**: tinted pill with optional dot (`color, label, showDot`). For any status: hadith grade, download state.
- **AppSettingsTile**: settings row, min 48 high, title over an optional value subtitle, optional leading and trailing, 38% opacity and no tap when disabled (`title, subtitle, leading, trailing, onTap, enabled, toggled`). A row whose trailing is a `Switch` passes `toggled` and wraps the switch in `ExcludeSemantics`, so screen readers get one node named by the title. Group rows in a `SurfaceCard`.
- **AppOption\<T\>** + **showAppOptionSheet\<T\>** (`app_option_sheet.dart`): pick-one modal sheet, `RadioGroup` over `RadioListTile` rows with an optional `leading` (e.g. a swatch dot) and `trailing` slot per option; selecting calls `onSelected` and closes. `footer` renders under the rows; `onClosed` runs once however the sheet closes.
- **ActionButtonsRow** + **ActionBtn** / **ActionBtn.primary**: row of equal-width 48-high buttons (`icon, label, onPressed, iconTrailing`). A label is one line and ellipsizes when the button is too narrow (large text scale, long translation). A button with `onPressed: null` draws at 38% opacity, like a disabled `AppSettingsTile`.
- **OrnamentDivider**: line ◆ line divider.
- **ScrollToTopFab**: wraps a scrollable and fades in a scroll-to-top button past `threshold` (`controller, child, threshold`).
- **AppRetryMessage**: centred message over a «try again» text button (`message, onRetry`). The inline failure state for a list, page or card; wrap it in a `SurfaceCard` when it stands alone.
- **AppListSkeleton** (`count`), **HomeSkeleton**: loading skeletons, see `loading-states.md`.
- **SplashBackdrop**, **SplashLoader**: the splash and landing brand backdrop and its three-dot loader.
- **backArrowIcon(context)**, **forwardArrowIcon(context)** (`directional_icons.dart`): HugeIcons arrows that point the right way in RTL and LTR.
- **skipBackIcon(context)**, **skipForwardIcon(context)** (`directional_icons.dart`): Material skip glyphs for previous/next transport buttons, mirrored in RTL.

## Other core widgets
- **PrettierTap**: shrink-on-press tap wrapper (`child, onTap, shrinkPixels`). Use for custom tappables instead of a bare `GestureDetector`.
- **ToggleWidget**: switches between `defaultChild` and `targetChild` on `value`.
