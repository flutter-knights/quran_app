# App size reduction, fully offline

**Date:** 2026-12-11
**Branch:** `perf/app-size`
**Status:** approved by the owner in the planning conversation, 2026-12-11

Units: MB = 10^6 bytes. "Stored" means a file is kept uncompressed inside the APK.

## Intent

The GitHub release `al-furqan-1.2.0.apk` is 361 MB (a fat APK carrying three ABIs); an arm64-only release build measures 310.5 MB. Users download that file from GitHub, on mobile data or Wi-Fi, and it then occupies the same space on the phone. The owner wants the largest reduction that keeps every mushaf page in the app, fully offline, without changing how pages are drawn; Goals lists the six changes that achieve it.

## Acceptance bar

Used everywhere below. The change passes when:

- the owner sees no difference on a device in any of the six reading papers (`MushafPaper`: cream, sepia, green, gray, night, slateNight), the ayah share card, the ayah reel, the splash logo or the onboarding headline;
- hadith Arabic search returns the same results in the same order;
- the owner accepts both adhan clips by ear.

Pixel-level differences inside the limits in "Page encoding rules" (§1) are accepted.

## Goals

- Apply the six reductions in Design §1–§6. Estimated result (not a pass/fail gate; the PR records the measured sizes): arm64 APK ≈137 MB (from 310.5 MB), default release APK ≈157 MB (from 361 MB).
- Stop the saving from regressing: a mushaf regeneration writes 16-level WebP files, and the suite fails if PNG pages come back, if the page set exceeds 110 MB, or if any body page or a sampled accent page is unquantised.
- Stop shipping x86_64 code in release APKs, and offer an arm64-only APK as the smallest download.

## Non-goals

- iOS size: §1 and §4–§6 shrink the iOS app too, but no iOS size target or measurement is part of this work.
- A Play Store AAB: the app ships only as a GitHub APK.
- Git LFS for the page images: it would avoid ≈100 MB of git history per future regeneration, but every clone would need LFS tooling.
- `--obfuscate` and the other reductions under "Rejected size reductions".
- Any change to how the reader, share card or reel draw pages (`MushafPageInk`, precaching, `share_card_renderer.dart`).

## Anti-goals

Outcomes that would make this a failure even if the APK shrinks as estimated, beyond failing the acceptance bar:

- Losing user data on upgrade.
- Breaking the adhan on Android or iOS.

## Current state

### Measurements

The "Bytes in APK" column comes from `flutter build apk --release --analyze-size --target-platform android-arm64`. The notes and the other measured figures in this spec come from Python (Pillow), `cwebp`, `ffmpeg`, `xz`, `gen_snapshot` and Dart (`archive`) trials run on 2026-12-11 on the development Mac; the PR description will list the commands.

| Contributor | Bytes in APK | Notes |
|---|---|---|
| `assets/mushaf/pages` (1208 PNG: 604 pages × a body layer and an accent layer) | 264,118,178 | Stored. Each file is 1536×2795 8-bit RGBA, every RGB value is (0,0,0): an alpha mask with 173–256 alpha levels. |
| `libapp.so` | 13,566,856 | 1.44 MB of it is DWARF/CodeSourceMap, which `--split-debug-info` moves out; current releases don't pass the flag. `quran_text_normal` (§4) compiles to 0.87 MB of code. |
| `libflutter.so` | 11,763,360 | |
| `res/raw/*_adhan.mp3` | 10,946,977 | 192 kbps stereo. The side channel (L−R)/2 is 45 dB below the mid channel, so the content is effectively mono. |
| `assets/json/ahadith_indices.zip` | 4,897,806 | Pretty-printed JSON, deflate. |
| Fonts, images (`assets/fonts`, `assets/images`, `assets/icons`, `QCF2BSML.ttf`) | 1,933,506 | Amiri-Regular never selected; `QCF2BSML` (the QCF surah-frame and basmala font) declared but only read from disk by the generator; 8 unreferenced images; `logo.png` 1024 px. |

The armeabi-v7a and x86_64 native libraries were not measured separately. From 361 − 310.5 = 50.5 MB for both, the estimates assume ≈20 MB for armeabi-v7a and ≈30 MB for x86_64; the release builds give the real figures.

### How pages are drawn

`MushafPageInk` paints the body layer tinted with the paper's ink colour and the accent layer (surah frames and ayah rosettes) tinted with the accent colour, each as `Image(color:, colorBlendMode: BlendMode.srcIn)`, so only alpha matters on screen. It shows a skeleton until both image streams have delivered a frame. Pages are precached ±1 in page and scroll mode. `keepLineInk` (`mushaf_grid.dart`) labels connected groups of non-zero-alpha pixels and keeps those belonging to one text line; the ayah share card and reel use it to crop a line from the page. Those pixel readers use `toByteData()`, which returns premultiplied RGBA, so RGB under alpha 0 always reads as 0.

## Alternatives considered

### Pages

Sizes are the bytes the 1208 files would take in the APK. Decode times are per layer, Pillow/libwebp on the Mac: they rank the formats; the emulator budget in §1 is the binding check. PSNR figures are measured against a Lanczos downscale of today's PNG (method in §1).

| Option | Bytes | Trade-off |
|---|---|---|
| **A. 16-level alpha, lossless WebP (chosen)** | 103,041,174 | Smallest at full resolution. ≈9 ms decode vs ≈6 ms for today's PNG. Needs `cwebp` in the generator and a `.webp` path. |
| B. 16-level alpha, 4-bit palette PNG | 113,164,748 | Same alpha as A, PNG decoder (not timed), no path change, 10 MB larger. |
| C. Downscale to 1080 px, 16-level WebP | 74,169,528 | PSNR falls from 27.7 dB (today's PNG scaled on the GPU) to 21.1 dB at 1290 px, and from 28.2 to 20.2 dB at 1440 px: softer glyphs on large phones. The share card and `keepLineInk` work in 1536-pixel coordinates and would need rework. |
| D. Draw pages from the QCF v2 page fonts (King Fahd Complex fonts, one per printed page, `assets/QCF2BSMLfonts/`) | 135.9 MB as a zip of the 604 fonts (not an APK build) | Larger than A. Rejected before in [the mushaf image-rendering spec](2026-05-15-mushaf-image-rendering-design.md) (cold-render lag shaping a new font per page). |

### Rejected size reductions

| Option | Saving | Why not |
|---|---|---|
| Download pages after install, Play Asset Delivery | ≈99 MB beyond this design (103 MB of pages minus ≈4 MB that would stay bundled for first use) | Breaks the owner's fully offline requirement (Intent): all but the bundled first-use pages would not work until a 103 MB download finished. The app ships as a sideloaded GitHub APK, so Play Asset Delivery has no channel. |
| `--obfuscate` | 0.2 MB | Needs `storagePrefix` overrides on `SettingsCubit` and `DownloadBookCubit` first (`hydrated_bloc` 11.0.0 keys storage on `runtimeType.toString()`, `hydrated_bloc.dart:377`) and an audit of other `runtimeType`/`toString` uses. |
| HugeIcons as an icon font | 0.32 MB | Rewrites every icon call site. |
| Font subsetting | 0.09 MB | A later ARB string with a glyph outside the subset would render in a fallback system font, not the app's typeface. |
| Packing the 604 bounds JSON into one file | 0.19 MB | Touches the reader's per-page bounds load. |
| Quran text tables as an asset | 2.65 MB | The `quran` package API is synchronous; loading an asset makes every caller async. |
| iOS notification clips (`.caf`, 1.2 MB) | 0.6 MB | Only by halving the sample rate, which cuts the upper band of the recitation. The Android change (§2) only drops a side channel 45 dB below the mid channel. |
| `timezone` `latest_10y` | 0.19 MB | Its data covers five years either side of the package's tz release, so it ends around 2030; a never-updated install would then schedule adhans an hour off in DST zones. |

Other alternatives sit with their sections, among them §1 (8 alpha levels, `-exact`), §2 (audio codecs), §3 (`--split-per-abi`), §5 (plain JSON, gzip).

## Design

### 1. Mushaf pages → 16-level lossless WebP

Saves 161.08 MB.

**Page encoding rules.** Alpha is snapped to multiples of 17, `round(a / 17) * 17`, giving 16 levels; RGB is black. The accepted limits:
- max alpha error 8/255;
- the basmala's 153 (0.6 × 255) stays exact;
- alpha 1–8 becomes 0 (≈3.5% of inked pixels). The share card's `alphaBounds` cutoff (`<= 8`) already ignores those; `keepLineInk` sees a different set of faint edge pixels, and [`line_ink_corpus_test.dart`](../../../test/features/surah/presentation/utils/line_ink_corpus_test.dart) must still pass.

PSNR method: each image is compared with a Lanczos downscale of today's PNG at the display width. Today's PNG scaled on the GPU scores 27.7 dB at 1290 px and the 16-level file 27.6 dB; at 1440 px, 28.2 and 28.1 dB. 8 levels was rejected: it moves the basmala to 146 and fails `line_ink_corpus_test.dart:78`.

**Assets.**
- The committed `.webp` files are built from today's committed PNGs: quantise, write a temp PNG, `cwebp -lossless -q 100 -m 6`. Each file is decoded back and its alpha compared with the quantised alpha before commit. The same quantised pixels, as palette PNGs, passed `line_ink_corpus_test.dart` in the 2026-12-11 trials; the PR records the WebP run. The `.png` files are deleted.
- `-exact` is not needed: `srcIn` ignores RGB on screen, and the pixel readers get premultiplied zeros under alpha 0.
- `AssetsDir.mushafPage` / `mushafPageAccent` return `.webp`; `test/core/constants/assets_dir_test.dart` follows.

**Generator.** `test/tools/generate_mushaf_assets_test.dart` quantises the rendered RGBA in Dart, writes a temp PNG and runs `cwebp` with the same flags, so a future regeneration writes the same format. When `cwebp` is not on `PATH` it fails naming the missing tool and `brew install webp`. Its header (output names, the stale pngquant note) is updated. Its size checks (body > 10 KB, accent < body) are run against the WebP output; a check that no longer holds is adjusted and the PR says why. The updated generator is run once after the WebPs are committed; its output must pass `verify_mushaf_assets_test.dart` and is then discarded.

**Regression tests.**
- `test/tools/verify_mushaf_assets_test.dart` (normal suite) gains: exactly 1208 `.webp` files and no `.png` in `assets/mushaf/pages`; a total under 110,000,000 bytes (unquantised lossless WebP measures 148.2 MB, today's PNGs 264 MB); every alpha value a multiple of 17 on the accent files of pages 1, 2, 187, 300 and 604.
- `line_ink_corpus_test.dart` already decodes all 604 body pages; inside that loop it also checks every alpha value is a multiple of 17.

**Share-card check.** The ayah-share tests use fake page images apart from one test that decodes page 1 and checks only its size, so they say little about real pixels, and the corpus test covers only the body layer. A one-off check (not committed) runs `ShareCardRenderer`'s line cropping on today's PNGs and on the WebPs for 60 ayahs, including every ayah on pages 1, 2, 187 and 604 (surah headers and rosettes on both layers), and compares the crop rectangles and kept-pixel counts. Crop rectangles must match; kept-pixel counts may differ only by the cleared alpha 1–8 pixels. The result goes in the PR.

**Stop conditions.** If the WebP set fails `line_ink_corpus_test.dart` or the share-card check, implementation stops and goes back to the owner; neither more levels nor a `keepLineInk` change is made unasked.

**Decode budget.** On the `Pixel_10_4` emulator (API 37, arm64, on the development Mac), profile build: for pages 1, 2, 50, 187, 300 and 604, decode each page's two layers cold (`imageCache.clear()` first) 5 times and time until both image streams deliver a frame. A temporary `integration_test`, not committed, does the timing. The median WebP time may exceed the median PNG time by at most 16 ms (one frame at 60 Hz); otherwise implementation stops and goes back to the owner. Both medians go in the PR. The same run records peak memory during a cold page jump for PNG and WebP (libwebp's lossless decoder holds a full-frame buffer while decoding); both figures go in the PR for the owner. The owner's page-jump and scroll checks run on one phone, whose model the PR records.

### 2. Adhan clips (Android only)

Saves 7.30 MB.

- Re-encode `android/app/src/main/res/raw/fajr_adhan.mp3` and `normal_adhan.mp3` to mono MP3 64 kbps, 44.1 kHz, same names and extension. Kotlin looks them up by resource name (`AdhanPlaybackService.kt`, `SoundPreviewPlayer.kt`, `AlertPlanner.kt`), so no code changes. 10,946,977 → 3,649,915 bytes.
- Not AAC in `.m4a`: measured at 64 kbps mono it is 3,730,299 bytes, larger than the MP3, and it changes the resource's file type; at 48 kbps (2,817,747 bytes) it saves 0.8 MB more at a bitrate nobody has judged by ear.
- Not Ogg/Opus (another 1–1.5 MB): Android's [supported media formats](https://developer.android.com/media/platform/supported-formats) list Opus in an Ogg container from Android 10 (API 29), and the app supports down to minSdk 24 (Android 7).

### 3. Release build

Saves 1.44 MB of debug info on arm64 (armeabi-v7a not measured) and drops x86_64 (≈30 MB, see Measurements) from the default download.

A new script, `scripts/build_release.sh`, next to the repo's other scripts:
- Builds two APKs:
  - `flutter build apk --release --target-platform android-arm,android-arm64 --split-debug-info=release-symbols/<version>/default` → `build/release/al-furqan-<version>.apk`, the default download; installs on armeabi-v7a and arm64-v8a devices.
  - The same with `--target-platform android-arm64` and `release-symbols/<version>/arm64` → `build/release/al-furqan-<version>-arm64.apk`, for 64-bit phones.
- `release-symbols/` sits at the repo root, gitignored, so `flutter clean` does not delete it; the script reminds the owner to attach it to the GitHub release.
- Checks each APK carries native code only for its target ABIs (`arm64-v8a armeabi-v7a`, or `arm64-v8a`). `android/app/build.gradle.kts` excludes the other ABIs' `lib/` folders at packaging time from the `target-platform` property, because a plugin's `libdartjni.so` otherwise ships `armeabi-v7a` and `x86_64` copies: a 32-bit-only phone would install the arm64 APK, pick the 32-bit folder and crash without `libflutter.so`.
- Compares each APK's signing-certificate SHA-256 (`apksigner verify --print-certs`, found in the newest `$ANDROID_HOME/build-tools/*/`; the script fails naming it when missing) with the certificate digest of the published 1.2.0 APK, committed in the script, and fails on a mismatch: an APK signed with any other key cannot install over 1.2.0, so users would have to uninstall and lose their data. 1.2.0 is signed with the development Mac's debug key (`CN=Android Debug`, SHA-256 `037f9f82…2a96`, checked during implementation), which `build.gradle.kts` falls back to when `android/key.properties` is absent; so the script does not require `key.properties`. Moving to a dedicated release key (with APK Signature Scheme v3 key rotation so updates keep working) is an owner decision outside this change.

Not `--split-per-abi`: the Flutter Gradle plugin rewrites the version code to `abi * 1000 + versionCode` there, so a later universal APK or Play AAB with the plain build number would be a downgrade. x86_64 (emulators, Chromebooks) gets no release APK; a developer who needs one passes `android-x64`. iOS keeps its usual `flutter build ipa`; §7 documents adding `--split-debug-info` to it, with no other iOS change.

### 4. Quran normal-text table

Saves 0.92 MB.

- `quran-1.4.1/` is the `quran` package vendored into the repo as a path dependency. Its `lib/quran_text_normal.dart` is a non-const `List` of 6,236 map literals (`{surah_number, verse_number, content}`, the undiacritised text used for search), so AOT emits code that builds every map at first access.
- It becomes `const List<List<String>> quranTextNormal`, indexed `[surah - 1][ayah - 1]`; a const list of strings is stored as data, not code. `QuranSearchIndexImpl.build` (`lib/features/search/data/quran_search_index_impl.dart`), the table's only reader, iterates surah and ayah indices.
- A one-off script generates the new file from the old one, checks every entry against the old map form, and asserts the old list is exactly 6,236 entries sorted by (surah, ayah) with no gaps, so search results keep their order. A committed test checks 114 surahs, each with `quran.getVerseCount(s)` entries, and the text of 1:1, 2:255 and 114:6.
- The saving is the 0.87 MB of builder code plus map metadata, measured with `gen_snapshot`.

### 5. Hadith Arabic search index → per-book `.json.xz`

Saves 1.72 MB.

- Each book's index maps hadith number to `{t: normalised Arabic text, c: chapter id, s: grade}`; the chapter and grade filters on the hadith search screen read `c` and `s`. Search walks the map in insertion order and takes the first 30 matches, so key order is part of the behaviour.
- Generate `assets/json/ahadith/<slug>.json.xz` for the 7 books (`sahih-bukhari`, `sahih-muslim`, `al-tirmidhi`, `abu-dawood`, `ibn-e-majah`, `sunan-nasai`, `mishkat`) from the **zip's** contents: minified, key order preserved, `xz -9e`. Not from the stale `assets/json/ahadith_indices/` folder: it holds the legacy form where each value is only the text string, with no chapter or grade.
- Format choice:

  | Format | Android (in APK) | iOS (installed) | Decompress, Bukhari, Dart on the Mac |
  |---|---|---|---|
  | Today's zip | 4.90 MB | 4.90 MB | 7 ms (`ZipDecoder`) |
  | Plain minified JSON | 4.61 MB (APK deflate) | 24.66 MB | n/a (parse only) |
  | Per-book `.json.gz` | ≈4.61 MB | ≈4.61 MB | not measured (native zlib, `dart:io`) |
  | **Per-book `.json.xz` (chosen)** | 3.18 MB | 3.18 MB | 29 ms (`XZDecoder`) |

- `pubspec.yaml` lists `assets/json/ahadith/`. Delete `ahadith_indices.zip` and the stale `assets/json/ahadith_indices/` folder.
- `AhadithArabicSearchLocalDataSource._loadIndex` loads only the book's file through `AssetsDir.jsonDir('ahadith/$slug.json.xz')` and decodes it with `XZDecoder` (package `archive`, already a dependency) in the existing `compute`. Any load or decode failure (missing asset, corrupt xz, bad JSON) leaves an empty index, as a missing zip entry does today, so nothing escapes as an unhandled async error.
- A one-off check during implementation (the zip is deleted afterwards) compares, for all 7 books, the ordered key list and every value of the new map with the zip's; the result goes in the PR. A committed unit test decodes a real `.json.xz` and checks entries and key order.
- **Decode budget.** On the `Pixel_10_4` emulator, profile build, Bukhari's index must be ready within 300 ms of `initBook` (median of 5). Otherwise switch to per-book `.json.gz` decoded with `dart:io`'s `gzip` codec, which saves ≈0.29 MB instead of 1.72 MB.
- `scripts/normalize_arabic_hadith.dart` writes minified JSON, and its header says to `xz -9e` into `assets/json/ahadith/`.

### 6. Unused or oversized assets

Saves ≈1.1 MB (images 0.51, Amiri-Regular 0.21, QCF2BSML 0.20, logo ≈0.15 is an estimate; the PR records the measured value).

- Delete the 8 unreferenced images: `header.png`, `header_2.png`, `mosque.png`, `splash_mosque.png`, `mosque.svg`, `mushaf.svg`, `surah_header.svg`, `icons/icon_star.svg`.
- Remove `Amiri-Regular.ttf` and its pubspec entry; `Amiri-Bold.ttf` stays. The two uses of the `.amiri` style, `welcome_step.dart:30` (`TS.bold24`) and `splash_page.dart:121` (`TS.extra32`), resolve to weight 700 or heavier.
- Remove the `QCF2BSML` font family from pubspec; keep the file for the generator.
- `logo.png` → `logo.webp`, lossless, scaled to 874 px tall: the 156 dp slot × the splash's 1.4 entry scale × a device pixel ratio of 4. Only alpha carries information because the splash tints the logo white. `splash_page.dart:113` loads `AssetsDir.imagesDir('logo.webp')`.

### 7. Docs that change with this

- `CLAUDE.md`: a release section with `scripts/build_release.sh`, the two APKs and which phones each is for (to copy into GitHub release notes), the iOS command (`flutter build ipa --split-debug-info=release-symbols/<version>/ios`) and keeping `release-symbols/` for `flutter symbolize`; `cwebp` on the mushaf regeneration line.
- `.claude/rules/theming.md`: Amiri is 700 only.
- `docs/FEATURES.md`: the hadith index lines (the Arabic search bullet, the stale-folder and full-zip notes, the "no test parses the real asset" note, the cleanup item) and the mushaf bullet that says the header band is drawn "in QCF2BSML glyphs" (the running head is runtime Cairo text in `RunningHead`; only the ornamental surah frame is in the accent layer).

## Expected result

| Build | Before | After (estimate) |
|---|---|---|
| arm64 APK | 310.5 MB | ≈137 MB (310.5 − 161.08 − 7.30 − 1.44 − 0.92 − 1.72 − 1.1) |
| Default release APK | 361 MB¹ | ≈157 MB (the arm64 figure + ≈20 MB of armeabi-v7a libraries, less their debug info) |

¹ The 1.2.0 release carries arm, arm64 and x86_64.

The PR quotes sizes measured from release builds of this branch.

## Risks and mitigations

| Risk | Mitigation |
|---|---|
| Slower page decode, seen as a longer skeleton on cold opens and page jumps (precache covers only neighbours) | Relative decode budget in §1; stop and ask the owner if missed; owner checks a page jump and a scroll fling on a phone. |
| Slower hadith index decode (pure-Dart LZMA), worst on 32-bit phones | 300 ms budget in §5 with gzip as the fallback; owner checks first search on a phone. |
| Hadith search results change order | Key order preserved and checked (§5). |
| A regeneration brings back unquantised pages, or a partial one leaves stray PNGs | The generator quantises itself; `verify_mushaf_assets_test.dart` checks count, format, total and sampled quantisation. |
| A regeneration with today's toolchain renders slightly different pixels | Committed pages come from today's PNGs, not a regeneration; the generator comparison is reported in the PR. |
| A different `cwebp` version produces different bytes | Tests check pixels; the ceiling leaves ≈7 MB headroom. |
| Losing user data on upgrade | No change touches Hive boxes, `hydrated_bloc` keys or downloaded books; the `versionCode` scheme is unchanged; the release script fails unless each APK's certificate matches the published 1.2.0 APK's. Owner installs over 1.2.0. |
| The adhan sounds worse | The owner listens to both before merging. |
| The adhan stops playing | Same resource names and MP3 format (§2), so the Kotlin lookups and MediaPlayer path are untouched; iOS clips are untouched; the owner plays both previews. |
| Faint edge pixels change a share-card crop | Share-card check in §1. |
| Higher peak memory while decoding WebP pages | Measured and recorded in the PR (§1); the owner decides. |
| Slow and 32-bit phones decode pages and the hadith index more slowly than measured | Not verified; the budgets run on the emulator only. |
| iOS's decoder mishandles lossless WebP alpha | Owner runs the mushaf and share card once on iOS; a failure stops the merge and goes back to the owner. |
| 16-level edges look banded when upscaled (landscape scroll mode, tablets) | Owner spot-checks landscape; a visible defect stops the merge. |
| A defect found after release | Revert the page commit; the PNGs stay in git history. |
| The repository grows by ≈103 MB, and ≈100 MB per future regeneration | Accepted (see Non-goals for why not Git LFS). |
| x86_64 users lose a release APK | Accepted; `android-x64` builds stay available to developers (§3). |

## Verification

Automated:
- `flutter analyze` and `flutter test` clean, including `line_ink_corpus_test.dart` and `verify_mushaf_assets_test.dart` against the WebP pages.
- The per-file alpha round-trip of the committed WebPs, the share-card check and the generator run (§1); the APKs' `lib/` folders listed in the PR.
- The hadith 7-book comparison, the Quran-text one-off check, and both decode budgets, recorded in the PR.
- `scripts/build_release.sh` passes the digest check on the development Mac and fails on a digest mismatch with a throwaway keystore; release APK sizes measured on this branch.

Owner, on a phone:
- Mushaf in each reading paper: page mode, scroll mode with a fast fling, a page jump, landscape.
- Ayah share card and one reel export.
- Both adhan previews, by ear.
- Hadith Arabic search with chapter and grade filters.
- Splash logo and onboarding headline.
- The release script run on the development Mac: an install over 1.2.0 that keeps settings, فواصل, saved ayat and downloaded books.
- One pass through the mushaf and share card on iOS.
