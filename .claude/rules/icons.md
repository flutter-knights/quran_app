---
description: Icons — AppIcon and AppIcons, directional icons mirror by themselves
paths: ["lib/**/*.dart"]
---

# Icons

- Draw every icon with `AppIcon(AppIcons.x, size:, color:, bold:, filled:)` (`core/widgets/icons/`). Never use `HugeIcon`, `HugeIcons.*` or Material `Icons.*` in a feature.
- A new icon is a named entry in `app_icons.dart` (`AppIconData`), taken from the HugeIcons stroke-rounded set. Name it by what it means in the app (`fasil`, `tafsir`, `reciter`), and reuse a name before adding one.
- **Directional icons** (`back`, `forward`, `next`, `prev`, `undo`, `list`) carry `mirrors` and flip with the text direction. Never write an `isArabic ? … : …` icon ternary, and never use `forward` for back navigation.
- An icon-only button is an `AppIconButton`; its `label` is required.
- Colour comes from `context.furqan`, or from the paper's `controls` on a mushaf page. Never a hex literal.
