---
description: Core widgets catalogue — always check before creating new widgets to prevent duplication
paths: ["lib/**/*.dart"]
---

# Core Widgets (`lib/core/widgets/`)

Before creating ANY widget, check this list. If a match exists, use it. A core widget knows no feature, entity or cubit, and reads colours from `context.furqan`.

## Layout (`layout/`)
- **AppPage** (`app_page.dart`): the frame of a screen: top bar, safe area, centred `contentWidth` (`title, subtitle, titleWidget, actions, root, big, onBack, bottom, child`). `root: true` drops the back button on a tab root. Give the inner scrollable `primary: true` so a second tap on the tab scrolls it up. **TopBar** is its bar alone, for the few screens that draw their own `Scaffold` (setup).
- **showAppSheet(context, builder:)** + **AppSheet** (`app_sheet.dart`): every bottom sheet (`title, child, trailing, onBack, onClose, footer, scrolls, closable`).
- **BottomAnchored** (`top, bottom, footer`): `top` and `bottom` spread over the height and scroll when they do not fit; `footer`, the main action, stays under them.
- **EaseSize** (`child`): eases a change of height. **TabReselect** / **TabReselectScope** (`maybeOf`, `isPageVisible(context)`): a second tap on a tab, and whether this page is the one on screen.

## Controls (`controls/`)
- **AppButton(label)** (`onPressed, kind, icon, filledIcon, small, expand, loading, autofocus, semanticsLabel`): `AppButtonKind` is `solid`, `tonal`, `outline`, `text`, `danger`, `dangerSolid`. One `solid` per screen or sheet.
- **AppIconButton(icon)** (`label, onPressed, selected, tonal, filled, color, size`), **AppIconButton.play** (`large`). `label` is what screen readers say.
- **AppRow** (`app_row.dart`: `title, subtitle, number, icon, lead, value, trailing, onTap, onLongPress, chevron, selected, kufic, enabled, color, semanticsLabel, padding`): the standard list row. With it: **RowGroup** (`children`, dividers between), **RowDivider** (`inset`), **SwitchRow** (`title, subtitle, icon, value, onChanged`), **RadioRow** (`title, subtitle, lead, trailing, selected, onTap`), **RadioMark** (`selected`), **SectionHeading(title)** (`actionLabel, onAction, top`).
- **SettingRow** (`setting_row.dart`: `title, subtitle, value, mark, lead, expanded, enabled, minHeight, chevron, liveRegion, onTap`), **SettingSwitch** (`title, subtitle, value, onChanged`), **RowGap**: rows of a settings screen.
- **AppSegmented\<T\>** (`app_segmented.dart`: `options` as `(value, label)` records, `selected, onChanged, label`): becomes radio rows when large text does not fit. **AppStepper** (same file: `value, decrease, increase, decreaseLabel, increaseLabel, semanticsValue`).
- **AppChip(label)** (`selected, onTap, icon, trailingIcon, enabled, semanticsLabel`) and **AppTag(label)** (`outlined`), both in `app_chip.dart`.
- **SearchField** (`controller, hint, onChanged, onSubmitted, focusNode, autofocus`).
- **AppTap** (`child, onTap, onLongPress, borderRadius, color`): any custom tappable, instead of a bare `GestureDetector` or `InkWell`.

## Feedback (`feedback/`)
- **Notice** (`title, message, tone, icon, action, onClose, live`): inline message; `live: true` reads it out when it appears; `NoticeTone` is `neutral`, `warning`, `error`, `working`.
- **StateView** (`icon, title, message, action, secondary`): the empty, failed or offline state of a page or list.
- **AppSkeleton** (`enabled, child`), **SkeletonRows** (`count, height`): see `loading-states.md`.
- **showAppSnack(context, message, actionLabel:, onAction:)**, **showSnackOn(messenger, …)** for a callback that outlives the page. With a screen reader a message stays until it is closed; `mayStay: false` where the close button cannot be reached.
- **confirmDialog(context, title:, message:, confirm:, cancel:, destructive:)** returns a `bool`; **AppDialog** (`title, content, actions`) through **showAppDialog** for anything else.
- **ReadFirst(child:)**: moves a screen reader to this node when the page or part appears.

## Type and line (`type/`, `line/`)
- **AppText(data)** (`role, color, weight, align, maxLines, direction, tabular, heading, semanticsLabel`): all text, see `theming.md`. **BigName(name)** (`role: TextRole.name` or `display`, `color, align`): the one big Kufam name of a screen; it stretches a known name with a kashida when it fits, and shrinks a long one.
- **InkLine** (`at` from 0 to 1, `ticks, dot, lite, label`): the day line and progress lines. **SegmentLine** (`ink_line.dart`: `count, done, now, height, label`): a line cut into counted parts.
- **FasilFlag** (`name, color, onColor, direction`), **FasilFlag.margin** (`color, direction`): the flag of a فاصل.
- **BrandMark** (`size, inkDot`), **BrandMark.word** (`width`). **LineTabIndicator**, **LineTrackShape**, **RingThumbShape** (`line_shapes.dart`) are already set in the theme.

## Icons and version
- **AppIcon(AppIcons.x)** (`size, color, bold, filled`), see `icons.md`.
- **AppVersion** (`app_version.dart`, `builder`): the installed version.
