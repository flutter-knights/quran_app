# Mushaf polish round: save the page, whole-reader dimming, ayah leaf, type sizes and corner radii, thin surah header, tighter margins

**Date:** 2026-12-12
**Branch:** `feature/mushaf-polish` (worktree `../quran_app-mushaf-polish`), from `origin/main` 1aa79fa8
**Status:** design, after EGM spec review stages 5–7

## Intent

The owner read the reader on a phone and listed six things that feel wrong or missing. He asked for the recommended solution to each and one PR that is ready to merge. The implementer made each design decision below; the owner can correct any of them in review. The decisions are collected in «Decisions taken by default».

1. **Saving a page.** The bookmark icon in the running head opens «أماكني», a list of places saved earlier. Nothing in it saves the page being read. The flow after pressing that icon must let the reader save this page.
2. **Brightness.** Lowering brightness in «العرض» dims only the page image. The running head, the page footer and the foot stay at full brightness. While the slider is dragged, the sheet fades to 12 %, so the slider itself disappears under the thumb. The owner asked for a sheet that is only partly transparent.
3. **The ayah leaf.** A long press on an ayah opens the leaf. The leaf and what its buttons open (the فاصل chooser and the study panel) need a redesign.
4. **Type sizes and corner radii.** In the mushaf reader they must follow the rest of the app.
5. **Surah header.** The surah header frame must be thinner.
6. **Margins.** The Quran text has too much paper around it. Reduce the margins as far as is sensible, without removing them.

## Decisions taken by default (owner delegated all)

- D1. The head icon opens the فاصل chooser aimed at this page; saving a page means placing a فاصل (§1).
- D2. One scrim dims the whole reader route; minimum brightness rises from 0.6 to 0.7 (§2).
- D3. The leaf gets one wide listen button and a row of three; the leaf and the study panel take the sheet shape (§3).
- D4. The reader follows the app's most used type tokens and radii; the app itself does not change (§4).
- D5. The surah frame is 0.70 of a line's height (from 0.885); the name is 1.12× the verse size (from 1.3×) (§5).
- D6. The page shows one fixed window of its art: 72 page pixels off each side, the empty bands off the top and bottom (§6).
- D7. Tests already failing on `main` are a declared exception to the "tests clean" rule (Constraints).

## Terms

- **Reader chrome.** Everything the reader route draws around the page:
  - the **running head** (back, surah chip, search, juz chip, bookmark icon) above the page;
  - the **page footer** («صفحة ١٨ · الحزب ٢») under it;
  - the **foot**: a bar of previous / «استماع» / «العرض» / next that a tap on the page shows or hides;
  - the **notice chip**: a one-line pill above the foot for hints such as «العودة إلى صفحة ١٢».
- **Page mode and scroll mode.** Page mode turns one page at a time. Scroll mode stacks all 604 pages in a list. Landscape always uses scroll mode.
- **Places.** The reader keeps three kinds of saved place, shown together in the «أماكني» sheet:
  - **«تابع القراءة»**: the last-read position, kept automatically.
  - **فواصل** (ribbons): exactly three named slots in the fixed order الورد، الحفظ، المراجعة. Each sits on one ayah of one page and is drawn as a coloured ribbon hanging from the page's top edge, with a labelled tail tab at its ayah's line. Ribbons are moved, not added. The three ribbon tops together form the **ribbon cluster**.
  - **المحفوظات** (saved ayat): any number of single ayat, marked by a dot in the page margin.

  Old app versions had page bookmarks; a one-time migration turned each into a saved ayah at the page's first verse.
- **Leaf.** The panel a long press on an ayah opens at the bottom of the reader. It lives inside the reader route, not as a modal sheet, and holds the ayah's actions and a short tafsir preview.
  - **Study panel:** the same ayah expanded to about two thirds of the screen, inside the route, with the full tafsir and previous / next ayah buttons. It opens from the leaf's «تفسير الآية» button or an upward swipe, and replaces the leaf until closed.
  - **Surah-banner leaf:** the leaf for a long press on a surah header. Its caption is the surah's «مكية، ٧ آيات» line. Its two buttons are «استماع من بداية السورة» and «استماع الصفحة كاملة».
- **Modal sheets.** Separate routes above the reader: the فاصل chooser, «أماكني», the menu, «العرض», share.
- **Paper colours.** The six reading papers (cream, sepia, green, gray, and the two night papers: night and slate night) each give these `MushafPaperX` colours:
  - `background` (the page);
  - `ink` (text);
  - `ink2` (ink at 78 % on the page, for captions);
  - `accent` (frame, rosettes, hairlines);
  - `leaf` (ink at 6 % on the page, for panels).
- **Page art.** Each page is two pre-rendered WebP alpha masks, tinted at runtime with the paper colours:
  - an **ink** layer: verse text, surah name, basmala;
  - an **accent** layer: surah frame, ayah-number rosettes.

  Both come from an opt-in Flutter test, `test/tools/generate_mushaf_assets_test.dart` (run with `GENERATE_MUSHAF_ASSETS=true`; needs `cwebp`). It draws from the QCF fonts (the King Fahd Complex's page-by-page Madani glyph fonts). Alpha is quantised to 16 levels to keep files small. Beside each page sits a bounds JSON with normalised rects:
  - every ayah line (`ayahs`);
  - each surah header frame (`headers`). No app code reads `headers` today.
- **Header band.** The horizontal strip of a page that holds one surah header: one text line's height.
- **Page pixels / dp.** "px" alone means page pixels of the 1536×2795 art; on-screen sizes are in dp.

## Goals, non-goals, anti-goals

Goals:
- G1. From the head icon, the reader can save the current page (§1).
- G2. Lowering brightness dims every part of the reader route, and the slider stays visible while it is dragged (§2).
- G3. The leaf, the study panel and the فاصل chooser are redesigned (§1, §3).
- G4. Reader type sizes and corner radii match the app's (§4).
- G5. The surah frame is visibly thinner (§5).
- G6. Less paper around the text, with some kept (§6).

Non-goals:
- No page-size setting and no immersive mode. This design supersedes phase 1 of `docs/superpowers/plans/2026-11-23-mushaf-full-page.md`. It keeps that plan's `PageCrop` name (see §6 for what changes), drops its `MushafPageFit` setting, and leaves phase 2 (auto-hide chrome) unbuilt.
- No change to فواصل or saved-ayat storage (Hive models, typeIds, migration).
- No new kind of saved place. «احفظ هذه الصفحة» places a فاصل, which serves as the page bookmark.
- No app-wide theme change. Item 4 brings the reader in line with the app; other features' sheets, buttons and the Bookmarks screen do not change.
- No redesign of the share sheet's content.
- No change to the page's line layout (15 lines, fixed pitch), and no change to any ayah rect in the bounds JSONs.

Anti-goals, which count as failure even if the item works:
- A1. Saving the current page takes more than two taps, counting the head icon.
- A2. Any ink cut off by the crop on any of the 604 pages.
- A3. Ribbons or saved dots drawn off the visible page, or a long press that selects the wrong ayah after the crop.
- A4. Any reader chrome left at full brightness when dimmed, or any reader text below 3:1 contrast at the lowest brightness.

## Research

Sources: [Holy Quran on the App Store](https://apps.apple.com/us/app/id1372025642), [Quran for Android feedback: "bookmarks simplification"](https://feedback.gtaf.org/board/p/bookmarks-simplification-reduce-steps-required-to-bookmark), [Ayah on the App Store](https://apps.apple.com/lb/app/ayah-quran-app/id706037876).

- In Holy Quran (iOS), the quick-toolbar bookmark icon saves the current page, and bookmarks are unlimited.
- Quran for Android users asked to cut the steps after the icon: a naming dialog, then a folder list.
- An Ayah reviewer notes that pages can be bookmarked in different colours.

Taken together: a page save should be one or two steps with no naming, and colour-coded page marks are an accepted idea. The three coloured فواصل already are colour-coded page marks.

## Approaches

### 1. Saving the page
- **A. One-tap save to المحفوظات** (Holy Quran style). Fastest, but a page save would be stored as a saved ayah at the first verse. That mixes page saves with ayah saves in one list, and a later ayah save of that verse looks like a page save.
- **A′. One tap places the suggested فاصل, with undo.** One step, but the tap moves a ribbon the reader did not choose. If the reader misses the undo, the ribbon they use as «where I stopped» has silently moved.
- **B. The head icon opens the فاصل chooser aimed at this page (chosen).** Each ribbon row says what a tap does, and the suggested ribbon is the filled button. Two taps; every write is explicit.
- **C. Keep «أماكني» and add a «هذه الصفحة» card on top.** The save stays one level inside a sheet whose main job is listing places.

The mockups (`docs/design-audit/mushaf/polish/variants.html`, renders `renders/v-0.png`, git-ignored, local to the build machine) compared ribbon rows with three ribbon tiles side by side. Tiles named no action (a tile only said «في صفحة ٥»), so the rows were chosen.

### 2. Dimming and the display sheet
- **A. One black scrim over the whole reader route (chosen).** One pointer-transparent layer above the reader's `Scaffold`. It costs one translucent rectangle per frame and no extra layer.
- **B. Real screen brightness** through a plugin (`screen_brightness`). It adds a native dependency. On iOS it changes the system brightness, which must be restored by hand. It would also dim the «العرض» sheet the reader is adjusting it from.
- **C. `ColorFiltered` around the reader.** It forces an offscreen layer every frame of a page turn.

While dragging:
- **A. Translucent sheet, solid slider card (chosen).** The reader sees the dim on the page and keeps the thumb in view.
- **B. Fade the sheet to 12 % (today).** The slider disappears.
- **C. A floating brightness pill** that replaces the sheet during the drag. It is a new widget and a jump in layout under the finger.

### 3. The ayah leaf and study panel
- **A. One wide listen button plus a row of three (chosen, mockup B).** Clear primary action; labels stay at 14.
- **B. Four equal tiles with the listen tile filled (mockup A).** Shorter, but labels drop to 12 in 85 dp tiles.
- **C. Reuse core `ActionButtonsRow`.** It is 44 dp high (below the 48 dp target) and uses app-palette colours on reading paper.
- **D. Make the leaf a modal sheet.** It would break the page slide that keeps the selected ayah visible above the leaf, and the reader's back-button handling.

### 4. Type sizes and corner radii
- **A. Map the reader to the app's most used tokens and radii (chosen).**
- **B. A reader-only type scale.** It keeps the drift the owner noticed.
- **C. Change the app theme (button text styles, sheet shapes).** It restyles every feature, which is out of scope for a reader polish.

### 5. Surah header
- **A. Generator parameters, then regenerate only header pages (chosen).** The frame is baked into the accent layer through `paintSurahFrame`, and the name into the ink layer.
- **B. Draw the frame and name at runtime** from the bounds JSONs' `headers` rects. Later changes would be code-only. But it needs the QCF header font at runtime, layout work on every header page, and the share card would have to draw the frame too.

### 6. Margins
- **A. One fixed window, 72 px off each side (chosen).** On tall phones, limited by width, the side crop is what enlarges the page. On phones limited by height, the leftover strip at the sides is the reader's own background, the same colour as the paper, so it looks the same as more paper.
- **A′. A fixed window with only 48 px off each side.** On the owner's phone, paper above line 1 would go only from about 58 dp to about 27 dp.
- **B. A side crop adapted to the reading area (48–72 px).** It gives the same text size as A on every screen and only widens the ribbons on phones limited by height, for a second crop mode the page view, the slide maths and the scroll maths must all agree on.
- **C. Top-align the page and leave the leftover under the foot.** Cheap, but the paper stays, only moved.
- **D. Regenerate the art with smaller margins.** It churns about 100 MB of assets and every bounds JSON, and changes the printed proportions.

## Design

### 1. Saving the page: the head icon opens the فاصل chooser for this page

`FasilChooser.show` takes one of three targets:

| Target | Opened from | Anchor ayah |
|---|---|---|
| ayah | the leaf's or study panel's «فاصل» button | the selected ayah |
| page | the head icon (`head-places`) | the page's first verse, from the page data (not a surah banner) |
| none | a tap on the ribbon cluster or a tail tab with no ayah selected | — (browse only) |

With an ayah selected, a ribbon or tail tap keeps today's behaviour: the ayah target, with the tapped ribbon suggested.

The chooser lists the three ribbons in slot order. `FasilRowSummary` is shared with the Bookmarks screen, so its own styles stay as they are. Each row is today's `FasilRowSummary`: swatch, name, location caption, and one trailing slot. Under the row, as today, sits one full-width action button.

Each row by state:

| Ribbon state | Trailing slot | Action button under the row |
|---|---|---|
| unset | — | «ضع هنا» (ayah and page targets) |
| placed on the target (the ayah itself, or anywhere on the page for a page target) | a check and «هنا» | — |
| placed elsewhere | «اذهب» | «نقل إلى هنا» (ayah and page targets) |

- With the none target, no row has an action button.
- One action button is the suggestion and is a `FilledButton`; the rest are `OutlinedButton`.
  - For an ayah target the suggestion is unchanged (`chooserPreselect`). Among ribbons not already on the ayah: the one on this page nearest before the ayah; else the nearest ribbon before it in the mushaf; else the most recently moved. With no placed ribbon, the first unset slot.
  - For a page target, the same rule runs with the page's first verse as the anchor, after leaving out ribbons already on the page. So the suggestion is the ribbon just behind this page, which a reader moving forward is advancing; else the most recently moved; else الورد for a reader with no ribbons.
- Titles and captions:
  - page target: title «احفظ هذه الصفحة», caption «صفحة ١٨ · البقرة · الجزء ١»;
  - ayah target: title «ضع فاصلًا عند <surah ayah>», caption «اختر الشريط، ويمكنك التراجع بعدها.»;
  - none target: title «الفواصل».
- Page and none targets end with a text button «كل أماكني» that opens the existing `PlacesSheet`.
- Results: `FasilChoice` gains `FasilOpenPlaces`. `FasilMoveHere(slot)` and `FasilGo(place)` are unchanged. The reader keeps the anchor it opened the chooser with and passes it to the existing move path (move, then a notice with undo). The move path no longer assumes a selected ayah.

The head icon shows state, from `FasilCubit` read beside the head's page selector:
- drawn in the ribbon colour (`MushafPaperX.ribbon`, so it follows the night papers) of the فاصل on this page; if several are here, the first in the order الورد، الحفظ، المراجعة;
- otherwise in `ink`.

The icon stays the HugeIcons outline bookmark: the set has no filled bookmark, and `.claude/rules/icons.md` forbids mixing icon sets in one bar.

Its tooltip is «احفظ هذه الصفحة». A tap always opens the chooser; it never removes a ribbon.

Accepted limits:
- Page saves are capped at three (the ribbons). Saving a fourth page moves a ribbon, with undo. Unlimited marks remain available per ayah through «حفظ الآية».
- «أماكني» moves one tap further from the head: the chooser footer, or the menu, which already lists it.

### 2. Dimming and the translucent display sheet

- **One scrim.** `MushafPage` puts a full-size, pointer-transparent black layer above its `Scaffold`, at opacity `1 - pageBrightness`, built only below 1.
  - It covers the running head, the page, the page footer, the foot, the notice chip, the leaf and the study panel.
  - It also covers the app background behind the status and navigation bars. The system's own status and navigation icons stay at full brightness.
  - The per-page scrim inside `MushafPageView` (key `page-brightness-scrim`) is removed, and the tests that look for it move to the route-level scrim (key `reader-brightness-scrim`).
- **Modal sheets** are separate routes, so they are not dimmed and keep full contrast on app surfaces. While one is open its barrier darkens the reader anyway. The exception is «العرض», whose barrier is transparent on purpose so the reader can watch the page while changing brightness.
- **Floor 0.7.** `Settings.minPageBrightness` rises from 0.6 to 0.7. Saved values below 0.7 are clamped up on read: `SettingsModel` already clamps to the minimum, and so does the cubit. Contrast at 0.7, all colours multiplied by 0.7:

  | Paper | basmala (60 % ink) on page | `ink2` caption on leaf | `ink` on leaf |
  |---|---|---|---|
  | cream | 3.59 | 4.96 | 7.48 |
  | sepia | 3.19 | 4.23 | 6.25 |
  | green | 3.37 | 4.57 | 6.88 |
  | gray | 3.72 | 5.19 | 7.79 |
  | night | 3.32 | 4.54 | 6.89 |
  | slate night | 3.32 | 4.52 | 6.84 |

  At 0.6 the basmala falls to 2.70:1 on both night papers. The tafsir label moves from `accent` to `ink2`: in `accent` it would measure 2.80:1 on cream at 0.7. Buttons in app `primary` / `onPrimary` keep their ratio under a uniform dim to within 0.1.
- **«العرض» while dragging.** The sheet draws its own rounded surface and its own drag handle: the route background is transparent and Material's handle is off, so the handle fades with the surface. While the brightness slider is dragged:
  - the surface goes to `surface` at alpha 0.72;
  - every section except brightness fades to opacity 0.2;
  - the brightness block, which always sits on its own `surfaceContainer` card (radius 12), stays at full opacity.

  The existing 140 ms fade between the two looks is kept.

### 3. The leaf, the study panel and the surah-banner leaf

All three take the app's sheet shape: Material 3's default bottom-sheet top radius, 28 dp, which the app's sheets use. Each also gets a drawn 32×4 dp handle in `ink` at 0.4. The square top with an `accent` hairline goes away.

- **Leaf header:**
  - the title «البقرة · الآية ١١٣» (`TS.bold16`, `ink`);
  - a caption «صفحة ١٨ · الجزء ١» (`TS.semi12`, `ink2`);
  - the sajda badge, unchanged;
  - a 48×48 dp close `IconButton` with the «إغلاق» tooltip (key `leaf-close`). It replaces the text-and-icon button and still clears the selection.
- **Study panel header:** the same title and caption, the sajda badge, and the existing «العودة للمصحف» text button (key `study-back`), restyled only. It keeps today's behaviour: back to the leaf, or clear the selection when the panel was opened by a long press.
- **Surah-banner leaf header:** the same title style, with the «مكية، ٧ آيات» caption it has today and the same close button. Its two buttons keep their keys (`leaf-surah-start`, `leaf-page`) and roles, at 48 dp: a `FilledButton` and an outlined `paperButton(outlined: true)`.
- **Actions** (`AyahActions`):
  - one full-width `FilledButton` «استماع من هنا» with the play icon, 48 dp, app `primary`;
  - then a row of three equal buttons, 48 dp each, background `colors.background`, a 1 dp `accent` border (the fill alone differs from the leaf by only 6 % ink), foreground `ink`, icon + `TS.semi14`;
  - labels shrink to fit on one line (a `FittedBox` scale-down, as the foot already does), so large text never overflows.
  - The leaf shows «تفسير الآية»، «فاصل»، «حفظ الآية». The study panel shows «فاصل»، «حفظ الآية»، «مشاركة».
  - «حفظ الآية» toggles: a check icon and «محفوظة» when saved, with `Semantics.toggled`.
  - Keys kept: `leaf-listen`, `leaf-tafsir`, `leaf-fasil`, `leaf-save`, `leaf-share`, `leaf-close`, `study-back`, `study-previous`, `study-next`, `leaf-surah-start`, `leaf-page`, `tafsir-lead`.
- **Tafsir lead** (shown when the tap setting is «المعنى», as today): a card with radius 12, background `colors.background` and padding 12, holding:
  - the label «التفسير الميسّر» (`TS.bold12`, `ink2`);
  - the text at `TS.regular14`;
  - a tap anywhere on the card opens the study panel, as the one-line preview does today; the text shows two lines.
- **Height.** On a 390×844 phone the leaf grows from about 230 dp to about 290 dp with the tafsir lead, and to about 200 dp without it. The page slide (§6) still lifts the selected ayah above it; the slide maths are unit-tested in `reader_rules_test.dart`, and the reader shell tests check that the playback bar and the study panel never cover the line being read.

### 4. Type sizes and corner radii in the reader

The target is the app's most used values, counted across home, settings, ahadith, search, notifications, qibla and core:

| Token | Uses | Role |
|---|---|---|
| `TS.regular14` | 26 | body text |
| `TS.semi12` | 17 | small labels |
| `TS.bold16` | 10 | sheet and panel titles |
| `TS.semi14` | 7 | button labels |
| radius 12 | 16 | cards and tiles |
| radius 8 | 6 | small fields and placeholder bars |

Sheets use the Material default; pills are stadium-shaped.

The sweep covers only the reader: `features/surah/presentation/pages/mushaf/` and `features/tafsir/presentation/widgets/tafsir_section.dart`.

| Today in the reader | Becomes | Where |
|---|---|---|
| `TS.medium14` body and captions (33 uses) | `TS.regular14` | leaf captions, tafsir text, notice chip, menu rows, «العرض» labels |
| `TS.bold14` text-button labels | `TS.semi14` | chooser «اذهب» and move buttons |
| `TS.medium12` section labels | `TS.semi12` | «العرض» |
| page footer `TS.medium14` | `TS.semi12` | page footer |
| radius 7 | 8 | loading-skeleton bars |
| radius 10 (inner 8) | 12 (inner 11) | «العرض» paper tile |
| radius 16 | 12 | the playback bar shown while audio plays |
| square leaf top with hairline | sheet top radius 28 and handle | leaf, study panel, surah-banner leaf |

The running-head chips stay `TS.bold14`, the weight `AppScreenAppBar` uses for titles. Test keys and semantics do not change. Text and outlined buttons on paper keep `paperButton()` (`.claude/rules/feature-widgets.md`).

### 5. Thinner surah header

The frame's height is a fraction of one text line's height. It drops from 0.885 to 0.70. The surah name, drawn inside the frame's central cartouche, drops from 1.3× to 1.12× the verse font size, and its downward nudge scales with the frame (12 px × 0.70 / 0.885).

These values are fixed. Renders of pages 2, 50, 106 and 187 at 0.70 / 1.12 (`docs/design-audit/mushaf/polish/renders/cmp70.png`) show a clearly thinner frame with the name fully inside the cartouche. Renders at 0.66 with the name scaled with the frame (`renders/cmp.png`) left the name smaller than the verse text. Strokes scale with the frame height, so they thin with it.

Checks `scripts/mushaf_header_band.py` runs on every rendered header:
1. **Vertical:** the name's ink stays inside the frame's outer border.
2. **Horizontal:** the name's ink stays inside the cartouche's curves. The frame keeps the column width while its height drops, so the cartouche gets narrower relative to the name. (A 6 % margin was tried first; today's committed art already leaves only about 6 % beside long names, so it flagged correct headers.)
3. **Ornament class:** if a frame changes between the narrow and wide ornament (`surahFrameIsNarrow`), the page is listed in the run's output for a visual check.

Regeneration, one path for every header page:
1. Render the header pages with the new values into a scratch folder: an opt-in filter (`MUSHAF_HEADER_PAGES_ONLY=true`) renders only pages whose bounds JSON has `headers`. A test-name filter cannot do this: it matches substrings, so "page 2" also runs pages 20–29 and 200–299.
2. **Band splice**, for every header page:
   1. decode `main`'s WebPs;
   2. in the accent layer, replace `main`'s old frame rect (from `main`'s `headers`) with the new render's pixels there: only the frame lives in that rect, since rosettes sit on ayah lines;
   3. in the ink layer, replace only the cartouche interior (where the name is), so descenders of neighbouring lines at the band's edges stay `main`'s;
   4. re-encode at 16 alpha levels with the generator's `cwebp` flags.
3. **Header-band gate**, the final assertion: each committed page differs from `main`'s art only inside its header bands, checked on decoded alpha.
4. **Bounds JSON.** Every committed JSON is `main`'s ayah rects with the new `headers` rects.

Pages without a header are never rewritten, so toolchain drift (a full regeneration of page 3 today changes 3,051 ink pixels) cannot reach them, and it cannot reach the non-header lines of header pages either.

The share card crops its header from the page band, so it picks up the new frame without code changes. Asset size stays about the same: the same pages, re-encoded the same way.

### 6. Tighter margins: the page crop

`PageCrop` (`features/surah/presentation/utils/page_crop.dart`) is a window of the 1536×2795 art in page pixels.

Measured ink across all 604 pages (ink and accent layers, alpha > 0):
- x 112–1424 (rosettes on page 443 reach x 112);
- y 160–2696.

The text column runs x 160–1379.

The window:
- **Vertical, fixed:** y 136–2720. That is 24 px of paper above the highest ink and below the lowest, 2584 px tall.
- **Sides, fixed:** x 72–1464, 1392 px wide. That leaves 40 px of paper beyond the widest ink (page 443's rosettes); more crop would make the ribbons too narrow.

One window serves page mode, scroll mode and the load-error page. The interface kept from the full-page plan: `aspect`, `toBoxX`, `toBoxY` and `pageRectIn(box)`, on one constant `PageCrop.window`. Dropped: the `none` / `bands` / `immersive` constants and `pageCropFor(fit:, autoHideChrome:)`.

**One boundary.** Ayah rects stay in page space everywhere: the entity, the cubit, the highlight painter, the hit test and the share card's grid maths. Only these places convert, each from the crop it is given:
- `MushafPageView`. It lays out at `crop.aspect`. A clipped box holds the full page stack (paper, ink, highlight, long-press detector), placed at `crop.pageRectIn(box)`, so hit testing and the highlight painter stay in page space. Saved dots and the ribbons sit above the clip, in box space.
- `leafSlide` and `pageHeadroom` in `reader_rules.dart`. They compute how far the page slides up so the selected ayah stays visible above the leaf or the notice chip. They use the window's aspect in place of `mushafPageAspect`. When a notice chip and the foot would cover the last line and the paper above the text runs out, `pageFit` eases the page smaller from the top by just enough, so a notice never covers the last line (an existing rule the fuller page would otherwise break).
- The scroll-mode page height, the scroll offset of a page number, and `_slideScrollTo`. The last one turns a line bottom into a scroll position when a selection or playback needs the list to move. All three use the window.
- `fasilTails` and `FasilGeometry.forPage`. They place each ribbon's tail at its ayah's line and size the ribbons to the margin. Ribbon sizing keeps today's rule (the page's own text start, capped at 0.11 of the page width), now measured from the window's edge. Every page's text starts at x 145 or later except page 443, whose rosettes start at x 113; there the ribbons stay narrow so they never touch the rosettes, as the existing margin test requires.
- The saved-dot overlay.

Callers pass page-space values; they never convert themselves.

Sizes on the owner's phone (412×915 dp, about 779 dp of reading area in page mode): the page is limited by width, and about 14 dp of leftover remains, split above and below.
- Text grows 1.10× (1536 / 1392).
- Paper above line 1 goes from about 58 dp to about 14 dp, and below line 15 from about 41 dp to about 14 dp.
- The ribbons' margin is 88 px of art, about 26 dp, against 43 dp today. Each ribbon's touch area stays its own vertical strip plus 8 dp, as the full-page plan specified.

On a 390×844 phone (limited by height already), text grows 1.08× (2795 / 2584).

**Ink guard.**
- `test/features/surah/presentation/utils/line_ink_corpus_test.dart` already decodes all 604 ink pages. It gains each page's alpha bounding box (alpha > 0), and the 604 accent layers are decoded the same way. It asserts both sit inside the window.
- The splice never writes outside the header bands, and its gate compares every page with `main`, so the corpus test above guards all committed art.
- The extra decode roughly doubles that test's run time, within its existing 5-minute timeout.

### 7. Docs that change with this

- `.claude/rules/feature-widgets.md` gains `PageCrop` and the chooser targets. Its `reader_rules` entry stops naming `mushafPageAspect` as the reader aspect.
- `CLAUDE.md`'s regeneration line gains the header-only render and the band-splice script.

## Verification

| Goal or anti-goal | Check |
|---|---|
| G1, A1 | Widget test: head icon, then «ضع هنا», places الورد on the page's first verse; two taps. |
| G2, A4 | Widget test: at brightness 0.7 the route scrim covers the head, footer, foot and leaf. Unit test: the minimum is 0.7 and stored 0.6 reads as 0.7. `mushaf_paper_contrast_test.dart` gains the dimmed cases (colours × `minPageBrightness`) asserting at least 3:1 for the basmala and the captions. |
| G2 | Widget test: while dragging, the brightness card is fully opaque and the other sections are at 0.2. |
| G3 | Widget tests for the leaf, the study panel and the chooser per target and state (§1 tables, §3 keys), including a 1.3× text-scale overflow check. |
| G4 | The typography ratchet does not rise; a reader-folder grep finds no `TS.medium14` and no radius 7, 10 or 16. |
| G5 | The generator's checks (§5) pass; the header-band gate passes on every committed page. |
| G6, A2 | Ink guard (§6). Unit tests for the window's conversions. |
| A3 | Widget test: a long press on the first line at the column edge selects the ayah. Scroll mode: the list extent equals width / `PageCrop.window.aspect` + gap, and `_slideScrollTo` puts the selected line bottom where the painter draws it. |
| Owner on device | A 20:9 phone in page and scroll mode, a night paper at the lowest brightness, a surah start page, a page with all three ribbons. |

## Constraints

- Repo conventions from the owner's global instructions: no code comments, no redundant type annotations, lean code.
- From `.claude/rules/`: `TS.*` only; colours from `context.colorScheme`, `context.palette` or `MushafPaperX`; `PositionedDirectional`; skeleton loading.
- New strings go in `intl_ar.arb`, `intl_en.arb` and `PendingS`; the PendingS sync test must pass.
- `typography_ratchet_test` counts must not rise.
- Rewritten pages are lossless 16-level WebP through `cwebp`, header pages only, through the band splice.
- **Declared exception to "tests clean" (CLAUDE.md).** On `main` today, `flutter analyze` has 0 errors and 0 warnings, but some tests already fail:
  - notifications repository and alerts sync;
  - playback audio focus and media session;
  - media art;
  - the menu sheet layout cases.

  The list is recorded before the build. This branch must add no failure and fix none outside its scope. The PR lists the existing failures so the owner can decide on them separately.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Ribbons get narrower (about 25 dp margin against 43 dp; narrower on page 443) | Today's no-touch sizing rule and its 604-page test; touch area of strip + 8 dp; owner check of a page with all three ribbons |
| A long press at the column edge lands on a ribbon instead of the ayah | Widget test (Verification, A3) |
| Scroll-mode slide or page tracking drifts | Extent and `_slideScrollTo` tests (A3) |
| Ink cut by the crop | Ink guard over all 604 pages and in the generator |
| Header art changes outside the header band | Band splice for every header page, then the header-band gate; JSONs keep `main`'s ayah rects |
| Long surah names overflow the narrower cartouche; ornament class flips | Generator's horizontal check and flip list (§5) |
| A stored brightness of 0.6 | Clamped to 0.7 on read; unit test |
| Larger leaf hides the selected ayah | Page slide plus the last-line test (§3) |
| Large text overflows the leaf's three-button row | Scale-down labels plus the 1.3× test |
| Page saves capped at three | Accepted (§1); unlimited per-ayah saves remain |
| Performance | One translucent rectangle for the dim; the crop is a clip and a transform of one image pair; no new decode work at runtime |
| Security and data | None: offline UI and asset change; no storage, network or permission change |
