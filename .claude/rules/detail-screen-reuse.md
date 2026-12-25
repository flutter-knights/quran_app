---
description: Building screens from the shared kit — no per-screen copies of bars, sections or rows
paths: ["lib/features/**/presentation/**/*.dart"]
---

# Screen Layout Reuse

- Page: `AppPage` (back button, title, optional subtitle and `actions`). Only the reader, the adhkar session, setup and the splash draw their own `Scaffold`. A sheet is `showAppSheet` + `AppSheet`.
- Sections: `SectionHeading` over `AppRow`s in a `RowGroup`; settings screens use `SettingRow` and `SettingSwitch`. No cards and no borders around groups.
- Page edges are `AppSpace.gutter`. Gaps: `Column(spacing: N)` / `Row(spacing: N)`, not `SizedBox` between every child.
- Main action: one solid `AppButton`, low on the screen, through `bottom:` of `AppPage`, `footer:` of `AppSheet`, or `BottomAnchored`.
- The page's scrollable is `primary: true`, with `MediaQuery.paddingOf(context).bottom` in its bottom padding.
- Loading, failed and empty: `loading-states.md`.
- Audio: `PlaybackCubit` is app-wide (`main.dart`), so playback survives navigation. Never create a second `PlaybackCubit` or `AudioPlayer` for the recitation in a screen.
- Computed values belong on the entity or in `presentation/utils/`, not inline in `build`.
- Routing and params: `routing-and-navigation.md`.
