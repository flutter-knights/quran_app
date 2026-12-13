# Mushaf polish round — implementation plan

Spec: `docs/superpowers/specs/2026-12-12-mushaf-polish-design.md`. Branch `feature/mushaf-polish`, worktree `../quran_app-mushaf-polish`.

Each task is one seam: test first (`superpowers:test-driven-development`), then code, then `flutter analyze --no-fatal-infos` on touched files and the task's tests, then a commit with explicit paths. Never stage `pubspec.lock`, `macos/Flutter/GeneratedPluginRegistrant.swift` or `windows/flutter/*` (pub-get noise). No code comments; no redundant type annotations. Commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

Baseline: `docs/reviews/egm/2026-12-12-mushaf-polish/baseline_failures_main.txt` (tests failing on `main`). A failure not in it is a regression.

### Task 1: `PageCrop` and the ink guard

Files:
- Create `lib/features/surah/presentation/utils/page_crop.dart`
- Create `test/features/surah/presentation/utils/page_crop_test.dart`
- Modify `test/features/surah/presentation/utils/line_ink_corpus_test.dart`

`page_crop.dart`:

```dart
import 'dart:math' as math;
import 'dart:ui';

import 'package:quran_app/features/surah/presentation/utils/reader_rules.dart';

class PageCrop {
  const PageCrop._();

  static const window = PageCrop._();

  static const side = 72.0;
  static const top = 136.0;
  static const bottom = 2720.0;

  double get width => mushafPageSize.width - 2 * side;
  double get height => bottom - top;
  double get aspect => width / height;

  double toBoxX(double x, double boxWidth) =>
      (x * mushafPageSize.width - side) / width * boxWidth;

  double toBoxY(double y, double boxHeight) =>
      (y * mushafPageSize.height - top) / height * boxHeight;

  Rect pageRectIn(Size box) {
    final sx = box.width / width;
    final sy = box.height / height;
    return Rect.fromLTWH(
      -side * sx,
      -top * sy,
      mushafPageSize.width * sx,
      mushafPageSize.height * sy,
    );
  }

  double boxHeightIn(Size area) => math.min(area.height, area.width / aspect);
}
```

Tests (`page_crop_test.dart`):
- `aspect == 1392 / 2584`.
- `toBoxY(136 / 2795, 500) == 0`, `toBoxY(2720 / 2795, 500) == 500`, `toBoxX(72 / 1536, 300) == 0`, `toBoxX(1464 / 1536, 300) == 300`.
- `pageRectIn(Size(1392, 2584)) == Rect.fromLTWH(-72, -136, 1536, 2795)`.
- `boxHeightIn(Size(412, 779))` equals `412 / aspect` (width-limited); `boxHeightIn(Size(390, 683)) == 683` (height-limited).

Ink guard (`line_ink_corpus_test.dart`): the test already decodes every `page_NNN.webp`. Add a helper `Rect alphaBounds(ByteData rgba, int w, int h)` (alpha > 0) — reuse `alphaBounds` from `features/ayah_share/presentation/utils/share_card_renderer.dart` if its signature fits; otherwise write the 10-line loop. For every page decode both `page_NNN.webp` and `page_NNN_accent.webp` and expect:

```dart
expect(bounds.left, greaterThanOrEqualTo(PageCrop.side), reason: 'page $n');
expect(bounds.right, lessThanOrEqualTo(1536 - PageCrop.side), reason: 'page $n');
expect(bounds.top, greaterThanOrEqualTo(PageCrop.top), reason: 'page $n');
expect(bounds.bottom, lessThanOrEqualTo(PageCrop.bottom), reason: 'page $n');
```

Keep the existing 5-minute timeout; if the run exceeds it, raise it to 8 minutes.

Run: `flutter test test/features/surah/presentation/utils/page_crop_test.dart test/features/surah/presentation/utils/line_ink_corpus_test.dart`.

Commit: `feat(mushaf): PageCrop window and ink guard`.

### Task 2: reader maths through the crop

Files:
- Modify `lib/features/surah/presentation/utils/reader_rules.dart`
- Modify `lib/features/bookmarks/presentation/utils/fasil_rules.dart`
- Modify `test/features/surah/presentation/utils/reader_rules_test.dart`
- Modify `test/features/bookmarks/presentation/utils/fasil_rules_test.dart`

`reader_rules.dart`: `leafSlide` and `pageHeadroom` map through the window:

```dart
double pageHeadroom({required Size area, required double pageTop}) {
  const crop = PageCrop.window;
  final boxHeight = crop.boxHeightIn(area);
  return (area.height - boxHeight) / 2 + crop.toBoxY(pageTop, boxHeight);
}

double leafSlide({
  required Size area,
  required double lineBottom,
  required double overlay,
}) {
  const crop = PageCrop.window;
  final boxHeight = crop.boxHeightIn(area);
  final bottom = (area.height - boxHeight) / 2 + crop.toBoxY(lineBottom, boxHeight);
  return (bottom - (area.height - overlay)).clamp(0.0, overlay);
}
```

Update the existing `leafSlide`/`pageHeadroom` expectations in `reader_rules_test.dart` to the crop maths (compute expected values with `PageCrop` in the test, plus one literal case: area 412×779, lineBottom 0.5 → box height 412·2584/1392 ≈ 764.8, bottom ≈ 7.1 + (1397.5 − 136)/2584·764.8).

`fasil_rules.dart`:
- `fasilTails` gains `required double Function(double y) toBoxY` and uses `toBoxY(bottom) - fasilTailHeight` instead of `bottom * pageHeight - fasilTailHeight`; `pageHeight` stays (box height, for `layoutTailTops`).
- `FasilGeometry.forPage` becomes `FasilGeometry.forPage({required double boxWidth, double? textLeft})`: margin = `max(0, PageCrop.window.toBoxX((textLeft ?? fasilDefaultTextLeft).clamp(0, fasilMaxTextLeft), boxWidth))`. The no-touch rule is unchanged.

Tests: tails convert through `toBoxY`; geometry on a 412-wide box with text at x 160 gives margin ≈ 26.05 (88 px × 412/1392); `mushaf_page_view_margin_test` keeps 'the margin never reaches the text' on all 604 pages, now as margin ≤ `toBoxX(textLeft, boxWidth)`.

Commit: `feat(mushaf): reader slide and ribbon maths in crop space`.

### Task 3: page view lays out the crop

Files:
- Modify `lib/features/surah/presentation/pages/mushaf/widgets/mushaf_page_view.dart`
- Modify `lib/features/surah/presentation/pages/mushaf/mushaf_page.dart`
- Modify `test/features/surah/presentation/pages/mushaf/widgets/mushaf_page_view_tap_test.dart`, `mushaf_page_view_places_test.dart`, `mushaf_page_view_margin_test.dart`, `test/features/surah/presentation/pages/mushaf/mushaf_page_follow_test.dart`

`MushafPageView` uses `const crop = PageCrop.window;` (no new parameter). Both branches use `AspectRatio(aspectRatio: crop.aspect)`. In the loaded branch:

```dart
LayoutBuilder(
  builder: (context, constraints) {
    final box = constraints.biggest;
    final page = crop.pageRectIn(box);
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: paperColors.background),
        ClipRect(
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: page,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MushafPageInk(...),
                    if (entity != null) highlight BlocBuilder (unchanged),
                    if (entity != null) long-press GestureDetector (unchanged; _hitTest divides by the page rect size it receives),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (entity != null) _SavedDots(..., boxHeight: box.height),
        _FasilLayer(...),
      ],
    );
  },
)
```

- The per-page brightness scrim is deleted here (Task 4 adds the route scrim).
- `_handleLongPress` passes the inner `LayoutBuilder` constraints of the page-rect stack, so `_hitTest` stays page-normalised. Wrap the inner stack in its own `LayoutBuilder`.
- `_SavedDots`: `top: crop.toBoxY(line.y + line.h / 2, boxHeight) - 3`.
- `_FasilLayer`: `FasilGeometry.forPage(boxWidth: constraints.maxWidth, textLeft: ...)` and `fasilTails(..., toBoxY: (y) => crop.toBoxY(y, constraints.maxHeight))`.

`mushaf_page.dart`:
- `didChangeDependencies`: `final newPageHeight = availableWidth / PageCrop.window.aspect;`
- `_slideScrollTo`: `_scrollOffsetFor(page) - position.pixels + PageCrop.window.toBoxY(lineBottom, _scrollPageHeight)`.

Tests:
- Tap test: a long press at the box point of the first line's centre (`crop.toBoxX/Y`) selects that ayah; a press at the box point of line 1 near the column edge (x = 0.11) selects it too.
- Places test: saved dot `top` and a ribbon tail `top` equal the crop conversions.
- Margin test: update to the crop margin.
- Follow test: `itemExtent` equals width / `PageCrop.window.aspect` + gap; `_slideScrollTo` lands the selected line bottom at `viewport - covered` (pump a selection on a lower line in scroll mode, read the scroll offset, compute the line's on-screen bottom with `PageCrop.window.toBoxY`).
- Replace every `mushafPageAspect` use in these tests with `PageCrop.window.aspect`.

Commit: `feat(mushaf): show the cropped page window in page and scroll modes`.

### Task 4: whole-reader dimming and the 0.7 floor

Files:
- Modify `lib/features/settings/domain/entities/settings.dart` (`minPageBrightness = 0.7`)
- Modify `lib/features/surah/presentation/pages/mushaf/mushaf_page.dart`
- Modify `test/features/settings/data/models/settings_model_test.dart`, `test/features/settings/presentation/cubit/settings_cubit_test.dart`, `test/features/surah/presentation/pages/mushaf/widgets/mushaf_page_view_brightness_test.dart` (move to `test/features/surah/presentation/pages/mushaf/mushaf_page_dim_test.dart` using `mushaf_page_harness.dart`)
- Modify `test/features/surah/presentation/utils/mushaf_paper_contrast_test.dart`

`mushaf_page.dart`: wrap the `Scaffold` so the scrim sits above everything in the route:

```dart
child: Stack(
  children: [
    Scaffold(...),
    BlocSelector<SettingsCubit, SettingsState, double>(
      selector: (s) => s.settingsModel.pageBrightness,
      builder: (context, brightness) => brightness >= 1
          ? const SizedBox.shrink()
          : Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  key: const ValueKey('reader-brightness-scrim'),
                  color: Colors.black.withValues(alpha: 1 - brightness),
                ),
              ),
            ),
    ),
  ],
),
```

Tests:
- Settings: clamp bounds become `[0.7, 1.0]`; a stored 0.6 reads back as 0.7 (`settings_model_test` lines ~100–127 and `settings_cubit_test` line 27).
- Dim test (harness): at brightness 0.7 one `reader-brightness-scrim` exists with alpha 0.3, its rect covers the `head-places` button, the page footer and the foot; no `page-brightness-scrim` remains; at 1.0 there is no scrim.
- Contrast test: for every `MushafPaper`, with all colours ×0.7, basmala (ink at 60 % over background) ≥ 3.0, `ink2` on `leaf` ≥ 4.0, `ink` on `leaf` ≥ 6.0 (the §2 table).

Commit: `feat(mushaf): dim the whole reader and raise the brightness floor to 0.7`.

### Task 5: «العرض» stays visible while dragging

Files:
- Modify `lib/features/surah/presentation/pages/mushaf/widgets/display_sheet.dart`
- Modify `test/features/surah/presentation/pages/mushaf/widgets/display_sheet_test.dart`

Changes:
- `show`: `backgroundColor: Colors.transparent`, `showDragHandle: false`, `elevation: 0`.
- `build`: a `TweenAnimationBuilder<double>` (140 ms) on `_dragging ? 1 : 0` produces `t`; the root is a `DecoratedBox` with `color: scheme.surface.withValues(alpha: lerpDouble(1, 0.72, t))` and `borderRadius: BorderRadius.vertical(top: Radius.circular(28))`, holding a drawn handle (`Container(width: 32, height: 4)`, `onSurfaceVariant` at 0.4, radius 2, 22 dp top padding as Material's), then the column.
- Every section except the brightness block is wrapped in `Opacity(opacity: lerpDouble(1, 0.2, t))`. The brightness label and slider sit in a `DecoratedBox(color: scheme.surfaceContainer, radius 12)` with padding 12, never faded. Keep the key `reading-sheet-body` on the root.
- Section labels `TS.medium12` → `TS.semi12`; keep-awake title `TS.medium14` → `TS.regular14`; `_PaperTile` radius 10 → 12 and inner `ClipRRect` 8 → 11.

Tests: while a drag is in progress (`tester.startGesture` on the slider and a move), the brightness card's nearest `Opacity` ancestor is absent or 1.0, the paper row's `Opacity` is 0.2, and the root decoration alpha is 0.72; after `up()`, all back to 1.0.

Commit: `feat(mushaf): translucent display sheet with a solid brightness card`.

### Task 6: the chooser's three targets and the head icon

Files:
- Modify `lib/features/surah/presentation/pages/mushaf/widgets/fasil_chooser.dart`
- Modify `lib/features/bookmarks/presentation/pages/widgets/fasil_row_summary.dart` (styles only: name `TS.semi14`, caption `TS.regular14`)
- Modify `lib/features/bookmarks/presentation/utils/fasil_rules.dart` (`pagePreselect`)
- Modify `lib/features/surah/presentation/pages/mushaf/widgets/running_head.dart`
- Modify `lib/features/surah/presentation/pages/mushaf/mushaf_page.dart`
- Modify `lib/l10n/intl_ar.arb`, `lib/l10n/intl_en.arb`, `lib/core/localization/pending_s.dart`
- Modify `test/features/surah/presentation/pages/mushaf/widgets/fasil_chooser_test.dart`, `running_head_test.dart`, `test/features/bookmarks/presentation/utils/fasil_rules_test.dart`, `test/features/surah/presentation/pages/mushaf/mushaf_page_shell_test.dart`

Strings (ARB + `PendingS`, same keys):

| Key | ar | en |
|---|---|---|
| `fasil_savePage` | احفظ هذه الصفحة | Save this page |
| `fasil_pageCaption(page, surah, juz)` | صفحة {page} · {surah} · الجزء {juz} | Page {page} · {surah} · Juz {juz} |
| `fasil_ayahTitle(place)` | ضع فاصلًا عند {place} | Place a marker at {place} |
| `fasil_ayahCaption` | اختر الشريط، ويمكنك التراجع بعدها. | Pick a ribbon; you can undo it. |
| `fasil_here` | هنا | Here |
| `fasil_allPlaces` | كل أماكني | All my places |

Chooser API:

```dart
sealed class FasilTarget extends Equatable { const FasilTarget(); }
final class FasilAyahTarget extends FasilTarget { const FasilAyahTarget(this.ayah); final AyahIdentifier ayah; ... }
final class FasilPageTarget extends FasilTarget { const FasilPageTarget(this.page, this.anchor); final int page; final AyahIdentifier anchor; ... }
final class FasilBrowse extends FasilTarget { const FasilBrowse(); ... }

final class FasilOpenPlaces extends FasilChoice { const FasilOpenPlaces(); ... }
```

`FasilChooser.show(context, slots:, target:, preselect:)`. Row logic, per §1's state table:

```dart
final here = switch (target) {
  FasilAyahTarget(:final ayah) => place?.ayah == ayah,
  FasilPageTarget(:final page) => place?.page == page,
  FasilBrowse() => false,
};
final canMove = target is! FasilBrowse && !here;
```

- trailing: `here` → `Row(check icon in primary, Text(s.fasil_here, TS.semi14))`; placed and not here → the existing «اذهب» `TextButton` (label `TS.semi14`); unset → none.
- action button under the row when `canMove`, unchanged keys `fasil-move-<slot>`, label `TS.semi14`.
- header: title and caption per target (`TS.bold16`, caption `TS.regular14` `onSurfaceVariant`); browse keeps `fasil_title`.
- footer for page and browse targets: `TextButton(key: ValueKey('fasil-all-places'), child: Text(s.fasil_allPlaces, TS.semi14))` → `Navigator.pop(context, const FasilOpenPlaces())`.

`fasil_rules.dart`:

```dart
FasilSlot pagePreselect({
  required Map<FasilSlot, Place> slots,
  required int page,
  required AyahIdentifier anchor,
}) => chooserPreselect(
  slots: {
    for (final e in slots.entries)
      if (e.value.page != page) e.key: e.value,
  },
  page: page,
  at: anchor,
);
```

`mushaf_page.dart`:
- `_openFawasil(FasilSlot? preselect)` keeps its signature for leaf, study and ribbon taps: the target is `FasilAyahTarget(selected)` when an ayah (not a banner) is selected, else `FasilBrowse()`.
- New `_savePage()` for the head: `anchor` = first real ayah of `state.currentPage` from `_mushafCubit.boundsFor(page)` (first bound with `ayah.ayah > 0`), falling back to `firstAyahOfPage` in `features/bookmarks` if bounds are empty; target `FasilPageTarget(page, anchor)`; preselect `pagePreselect`.
- One `_runChoice(choice, anchor)` handles `FasilGo` (jump), `FasilMoveHere` (`_moveFasil(fawasil, slot, anchor)`), `FasilOpenPlaces` (`_openPlaces()`).
- `RunningHead` gets `onPlaces: _savePage` and `markedBy: FasilSlot?`, read with a `BlocSelector<FasilCubit, FasilState, FasilSlot?>` nested in the head's builder: the first slot in `FasilSlot.values` whose place is on `page`.

`running_head.dart`: new `final FasilSlot? markedBy;` and `final MushafPaper paper;` (the reader already has `settings.mushafPaper`). The places button uses `HugeIcon(icon: HugeIcons.strokeRoundedBookmark02, color: markedBy == null ? colors.ink : paper.ribbon(markedBy!))`, tooltip `s.fasil_savePage`, same key `head-places`.

Tests:
- Chooser: per target and state — ayah target unset row shows `fasil-move-wird` «ضع هنا»; page target with الورد on the page shows `fasil_here` and no `fasil-move-wird`; placed elsewhere shows `fasil-go-*` and `fasil-move-*`; browse shows no `fasil-move-*`; `fasil-all-places` pops `FasilOpenPlaces` (page and browse only).
- `pagePreselect`: ribbons on the page are skipped; nearest ribbon before the page wins; no ribbons → `wird`.
- Running head: icon colour equals `paper.ribbon(slot)` when `markedBy` is set, `ink` otherwise; tooltip «احفظ هذه الصفحة».
- Shell test (harness): tap `head-places`, tap `fasil-move-wird` → `FasilCubit.state.slots[wird]` sits on the page's first ayah; exactly two taps.
- `pending_s_test` passes.

Commit: `feat(mushaf): save the page from the head through the فاصل chooser`.

### Task 7: leaf, study panel and surah-banner leaf

Files:
- Modify `lib/features/surah/presentation/pages/mushaf/widgets/ayah_leaf.dart`, `ayah_actions.dart`, `ayah_study_leaf.dart`
- Modify `lib/features/tafsir/presentation/widgets/tafsir_section.dart` (lead card styling only)
- Create `lib/features/surah/presentation/pages/mushaf/widgets/leaf_sheet.dart`
- Modify `lib/l10n/intl_ar.arb`, `lib/l10n/intl_en.arb`, `lib/core/localization/pending_s.dart`
- Modify `test/features/surah/presentation/pages/mushaf/widgets/ayah_leaf_test.dart`, `ayah_study_leaf_test.dart`

Strings: `leaf_pageJuz(page, juz)` «صفحة {page} · الجزء {juz}» / "Page {page} · Juz {juz}"; `leaf_saved` «محفوظة» / "Saved".

`leaf_sheet.dart` — the shared shape:

```dart
class LeafSheet extends StatelessWidget {
  const LeafSheet({super.key, required this.colors, required this.child});

  final MushafPaperColors colors;
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: colors.leaf,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Container(
            width: 32,
            height: 4,
            decoration: BoxDecoration(
              color: colors.ink.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        child,
      ],
    ),
  );
}
```

`AyahLeaf`: replace `Material(color: colors.leaf, shape: Border(...))` with `LeafSheet`. Header row: title `TS.bold16`; caption under it — banner: `surahCaption` (`TS.semi12`, `ink2`); ayah: `leaf_pageJuz` from `QuranMetaService.getPageMeta(page)` (page via `QuranPageService.getPageForAyah`, both through `sl`), localized digits. Sajda badge unchanged. Close: `IconButton(key: ValueKey('leaf-close'), tooltip: S.of(context).playback_close, constraints: BoxConstraints.tightFor(width: 48, height: 48), icon: HugeIcon(icon: HugeIcons.strokeRoundedCancel01, color: colors.ink, size: 20))`. Banner buttons: `FilledButton` stays; the outlined one uses `colors.paperButton(outlined: true)` merged with `minimumSize: Size(0, 48)`.

`AyahActions` layout:

```dart
Column(
  mainAxisSize: MainAxisSize.min,
  spacing: 8,
  children: [
    FilledButton.icon(
      key: const ValueKey('leaf-listen'),
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      onPressed: onListen,
      icon: HugeIcon(icon: HugeIcons.strokeRoundedPlay, color: scheme.onPrimary, size: 20),
      label: Text(s.leaf_listenFromHere, style: TS.semi14),
    ),
    Row(
      spacing: 8,
      children: [for (final action in secondary) Expanded(child: action)],
    ),
  ],
)
```

`_Action` becomes a 48 dp-high `Material(color: colors.background, shape: RoundedRectangleBorder(radius 12, side: BorderSide(color: colors.accent)))` → `InkWell` → `Row(mainAxisAlignment: center, spacing: 6, [HugeIcon size 20, Flexible(FittedBox(fit: BoxFit.scaleDown, child: Text(label, TS.semi14, maxLines: 1)))])`, keeping `Semantics(button: true, toggled:)`. Save action: label `saved ? s.leaf_saved : s.leaf_saveAyah`, icon check when saved. Secondary list: leaf (`onTafsir != null`) = tafsir, fasil, save; study = fasil, save, share. Keys unchanged.

`AyahStudyLeaf`: wrap in `LeafSheet`; header title/caption as the leaf; `study-back` stays a `TextButton` with `colors.paperButton()`, label `TS.semi14`; `study-previous`/`study-next` use `colors.paperButton(outlined: true)` at 48 dp.

`TafsirSection` lead mode (`lead: true`): a `DecoratedBox(color: background param, radius 12)` with padding 12; label «التفسير الميسّر» `TS.bold12` in `mutedInk`; text `TS.regular14` in `ink`; «اقرأ المزيد» `TextButton` with `buttonStyle`. Add `final Color? surface;` passed `colors.background` from the leaf. Body text in full mode: `TS.medium14` → `TS.regular14`.

Tests:
- Leaf: keys `leaf-listen` (a `FilledButton`), `leaf-tafsir`, `leaf-fasil`, `leaf-save`, `leaf-close` present; the leaf's `Material` shape has top radius 28; caption «صفحة … · الجزء …» shows; save toggles the label to «محفوظة» with `toggled` semantics.
- At `MediaQuery(textScaler: TextScaler.linear(1.3))` on a 360-wide surface, no overflow exceptions (`tester.takeException()` is null).
- Banner: `leaf-surah-start`, `leaf-page`, `surahCaption` shown, close present.
- Study: `study-back` behaviour unchanged (existing tests), share present, tafsir absent from the row.
- Height: in the harness on 390×844, select the last line of page 2, the selected line's on-screen bottom ≤ the leaf's top.

Commit: `feat(mushaf): leaf, study panel and banner leaf as paper sheets`.

### Task 8: type sizes and corner radii in the reader

Files: every file under `lib/features/surah/presentation/pages/mushaf/` still using the old values after Tasks 5–7, plus `lib/features/tafsir/presentation/widgets/tafsir_section.dart`.

Apply the §4 table:
- `TS.medium14` → `TS.regular14` (body and captions), except the page footer → `TS.semi12`.
- `TS.bold14` text-button labels → `TS.semi14` (menu actions). Running-head chips stay `TS.bold14`.
- `TS.medium12` → `TS.semi12`.
- `BorderRadius.circular(7)` → 8 (skeleton bones); `16` → 12 (playback bar in `player_leaf.dart`).

Find the sites with `grep -rn "TS.medium14\|TS.medium12\|TS.bold14\|circular(7)\|circular(10)\|circular(16)" lib/features/surah/presentation/pages/mushaf lib/features/tafsir/presentation/widgets/tafsir_section.dart`.

Tests: `flutter test test/features/surah test/features/tafsir test/config` — the typography ratchet must not rise (if a count drops, lower the ratchet's baseline in the same commit as its own convention says). Fix golden or finder expectations that pinned the old styles.

Commit: `style(mushaf): reader type sizes and radii follow the app`.

### Task 9: thinner surah header

Files:
- Modify `test/tools/generate_mushaf_assets_test.dart`
- Create `scripts/mushaf_header_band.py`
- Rewrite `assets/mushaf/pages/page_NNN.webp`, `page_NNN_accent.webp`, `assets/mushaf/bounds/page_NNN.json` for header pages only, through the band splice

Generator:
- `_frameHeightFraction = 0.70`; the name `fontSize * 1.12`; `_nameDyOffset = 12 * 0.70 / 0.885`.
- Header-only filter: read `Platform.environment['MUSHAF_HEADER_PAGES_ONLY'] == 'true'`; register `test('generate page $n', ..., skip: headerOnly && !_hasHeader(n))` where `_hasHeader(n)` is true when the page's committed bounds JSON has a non-empty `headers` list.
- Checks for every header written (fail the test with the page and surah):
  1. vertical: the name's ink bbox (alpha > 0 in the ink layer inside the frame rect's cartouche) keeps ≥ 6 % of the cartouche's inner height above and below;
  2. horizontal: the name's ink bbox keeps ≥ 6 % of the cartouche's inner width at each end;
  3. print `ornament flip: page N` when `surahFrameIsNarrow` differs between the old and new frame heights for that rect.
- Generator ink guard: assert every layer's alpha bbox sits inside `PageCrop.window`.

`scripts/mushaf_header_band.py` (Pillow, `dwebp`/`cwebp` on PATH). One path for every header page:
- `render`: runs the generator with `GENERATE_MUSHAF_ASSETS=true MUSHAF_HEADER_PAGES_ONLY=true`, then copies the rewritten header-page WebPs and JSONs to a scratch folder and restores `assets/mushaf` from git, so the render is only a source of pixels.
- `splice`: for each header page (pages whose `main` JSON has `headers`), start from `main`'s two layers; accent: copy the scratch render inside `main`'s old frame rect; ink: copy the scratch render inside the cartouche interior (the frame rect's central 390-unit cartouche, from `paintSurahFrame`'s geometry); quantise to 16 levels (`round(a / 17) * 17`); encode with the generator's `cwebp` flags into `assets/mushaf/pages`.
- `json`: write each header page's JSON as `main`'s `ayahs` plus the scratch render's `headers`.
- `gate`: for every page, decode the working-tree and `git show main:` layers; fail on any alpha difference outside the header bands (each band = a `main` header rect's centre ± one line pitch / 2, full width).

Run:

```bash
python3 scripts/mushaf_header_band.py render
python3 scripts/mushaf_header_band.py splice
python3 scripts/mushaf_header_band.py json
python3 scripts/mushaf_header_band.py gate
flutter test test/features/surah/presentation/utils/line_ink_corpus_test.dart
```

Render pages 2, 50, 106, 187 and every flipped page with `dwebp` to the scratchpad and look at them before committing.

Commit: `feat(mushaf): thinner surah header frame` (assets, generator, script).

### Task 10: docs

Files:
- Modify `.claude/rules/feature-widgets.md`: add `page_crop.dart` (`PageCrop.window`: the fixed window of the page art the reader shows in both modes; `toBoxX`/`toBoxY`/`pageRectIn`/`boxHeightIn`) to the `surah` utils entry; `FasilChooser` targets (`FasilAyahTarget`, `FasilPageTarget`, `FasilBrowse`) and `pagePreselect` in the bookmarks entry; `LeafSheet` among the reader widgets; note `mushafPageAspect` is the art's aspect, the reader's is `PageCrop.aspect`.
- Modify `CLAUDE.md`: the regeneration line adds `scripts/mushaf_header_band.py` (render, splice, json, gate) for header-only changes.

Commit: `docs: PageCrop, chooser targets and header-only regeneration`.

### Task 11: verify and open the PR

```bash
dart format $(git diff --name-only main... -- '*.dart')
flutter analyze --no-fatal-infos
flutter test
```

Compare failures with `baseline_failures_main.txt`. Then `git push -u origin feature/mushaf-polish` and `gh pr create --base main` with: summary per owner item, before/after renders (page 18 margins, header, leaf, chooser), the declared test exception listing `main`'s failing tests, and the test plan. Body ends with `🤖 Generated with [Claude Code](https://claude.com/claude-code)`. Do not merge.
