# الأذكار والأدعية (Adhkar): design

Date: 2026-12-24. Branch: `feature/adhkar`.
Approval: the owner delegated every decision for this feature ("all recommended things") before going offline. Each choice made for them is marked **[call]** and repeated in the pull request.

## 1. Intent

Give the app a place for daily adhkar and du'as that is worthy of the mushaf next to it: open it, and the right set for this time of day is already there, with the words large, the source honest, and the place never lost.

**Goals**
1. One tap from Home to the adhkar that fit this moment.
2. Count without looking, and never lose the count.
3. Find the du'a for a situation (travel, illness, leaving the house) in seconds.
4. Every word traceable to a named hadith or verse.

**Non-goals (v1)**: reminders or notifications, audio, translation or transliteration of the texts, user-written du'as, sync.

**Anti-goals**: streaks, scores, "you missed" wording, ads, prompts inside a session, a religious text or grade that cannot be traced.

## 2. Evidence behind the design

- 3,018 public store reviews of 16 adhkar apps. The clearest functional complaint is losing the place after leaving the app or locking the phone. Next: small count buttons, a reset beside the counter, text taps that navigate, streak nagging.
- Four HTML mockups, judged by two independent reviewers with measured probes. Both chose **the hub of variant D and the reader of variant A**. Files are local, in `docs/design-audit/adhkar/` (git-ignored).
- Defect found in all four: after the last repetition a thumb still in motion completes the next one-time dhikr before it is read.

## 3. Approaches considered

| | How | Trade-off |
|---|---|---|
| **A. Bundled, verified text (chosen)** | One JSON asset; a test proves each prophetic text against the hadith books already in the app | Offline and checkable. Adding content means a release |
| B. Remote adhkar API | Fetch categories, cache in Hive | Content can grow without a release, but someone else's text and grading would appear unverified, and the first run needs a network |
| C. An adhkar package from pub.dev | Dependency supplies texts and counts | Fastest, but no traceable source per item and nothing to test it against |

## 4. Content

`assets/json/adhkar.json`: 15 categories, 146 items.

- **Sets** (counted, in a fixed order): morning, evening, afterPrayer, sleep, waking, tasbih.
- **Occasions** (read, not counted): prayer, mosque, home, travel, nature, distress, illness, comprehensive, quranDuas.

```json
{"id":"morning","kind":"set","title":{"ar":"…","en":"…"},"items":[
  {"id":"morning-asbahna","title":{"ar":"…","en":"…"},
   "text":"…"  |  "quran":[[112,1,4]],
   "count":1,
   "source":{"book":"sahih-muslim","hadith":"6908"},
   "wording":{"book":"…","hadith":"…"},
   "virtue":{"text":"…","source":{"book":"…","hadith":"…"}},
   "note":{"ar":"…","en":"…"}}]}
```

- Exactly one of `text` and `quran`. Qur'anic items carry references only; the words come from the bundled `quran` package.
- `source` is the hadith that establishes the practice. `wording` appears only when the words come from another hadith. `virtue.source` appears only when it differs from `source`. A Qur'anic du'a may have no hadith at all.
- `note` holds what a reader must know to use the text correctly, for example that «أو قال» in the istikhara du'a is the narrator's.

**Rules, enforced by a test that reads the real assets**
1. Each `text` and `virtue.text`, with vowels removed and letters normalised, is contained in its cited hadith.
2. One exception, named in the test: `morning-asbahna`. Muslim 6908 gives the evening form and says he said it in the morning too. The test turns the published morning form back into the evening form and compares that. **[call]**
3. Ids are unique, counts positive, books among the seven bundled, verse ranges valid, Arabic text vowelled, notes in both languages.

**No grade is shown in this feature. [call]** The bundled `s` field marks 3,937 of 3,956 Tirmidhi hadiths and all 6,293 Mishkat hadiths as sahih, including some whose own text calls them weak. The reference is shown; the grade is not claimed.

**Left out on purpose [call]**: well-known items whose text or grading could not be established from the bundled books, among them morning and evening Ayat al-Kursi, «رضيت بالله ربًا», «حسبي الله» seven times, «اللهم عافني في بدني», «اللهم إنك عفو تحب العفو». The pull request lists them for the owner.

## 5. Screens

### 5.1 Hub, «الأذكار والأدعية» (`/adhkar`)
App bar with search and favourites. Then:

```
الفجر  ٥:١٣  o  أذكار الاستيقاظ
             ✓  أذكار الصباح               تمّت
الظهر ١١:٥٢  o  أذكار بعد الصلاة        بعد كل صلاة
العصر  ٢:٥٥  ●  ┌ أذكار المساء      وقتها الآن ┐
             |  │ first line of the next dhikr │
             |  └ ٤ من ١٢            [متابعة]  ┘
العشاء ٦:٤٥  o  أذكار النوم

أدعية لكل حال
السفر              الكرب والهم والدَّين
… two columns, tasbih last
```

- **Day rail**: five sets on the day's prayer times. The current one opens into a card with its next dhikr and one button: «متابعة» when a place is saved, «البدء» otherwise.
- Window by last prayer that has entered: Fajr and sunrise → morning; Dhuhr → after prayer; Asr and Maghrib → evening; Isha until Fajr → sleep.
- **No prayer times known**: the same rail with prayer names, no times and no current card. Never a guessed window.
- A finished set shows a tick and «تمّت» while its progress is fresh (5.6). An unread set is an open ring with no wording.
- **Occasion index**: name and icon in two columns, one column when the text scale makes names wrap badly.

### 5.2 Occasion list (`/adhkarCategory`)
Rows of title and first line, one per du'a, at least 56 px. Tapping opens the reading screen at that du'a. Favourites and search results use the same rows with the category name added. A list was chosen over a swipeable strip of names because the Qur'anic category has 21 entries.

### 5.3 Reading a du'a (`/adhkarReading`)
The leaf (5.4) in a horizontal pager over the list it was opened from. Count, if above one, is written in words («سبع مرات»). The foot has three buttons: favourite, share, copy.

### 5.4 Session reader (`/adhkarSession`)
```
| >   أذكار المساء · ٤ من ١٢     ≡ أ |  list of the set, reading options
|                                    |
|            the dhikr               |  leaf: scrolls alone
|   ____                             |
|   virtue, then note                |
|------------------------------------|
| صحيح مسلم ٦٩٠٩ ‹      ♡   ↶ تراجع |  48 px, 8 px above the zone
|====================================|
|            ٣٧ من ١٠٠               |  counting zone, full width, 184 px
|   ooooo  ----   *********          |  the strand
|            المس للعدّ              |
```

**Leaf.** Dhikr in Scheherazade New at 40, 34 or 28 px by length (up to 4 words, up to 16, longer), times the reader's text size. Centred up to 30 words, start-aligned beyond. System text scale is clamped to 1.3 on the leaf so the two do not multiply. The title appears only when the text does not already begin with it. Verses sit in ﴿ ﴾ with ayah marks and never repeat the basmala. A fade at the lower edge shows that more text follows.

**Counting zone.** Same height on every dhikr: 184 px, or 30% of the available height when that is smaller, never under 96. Edge line in `secondary` (3:1). It holds «٣٧ من ١٠٠», the strand and a permanent label. One-time dhikr say «مرة واحدة» and «المس بعد القراءة».

**Strand** (the memorable element). One bead per repetition on a sagging line, with a gap under the thumb. A tap carries one bead across. Waiting beads are outlined, counted ones filled in primary ink. Up to 4 beads are large; more are small and run off both edges, with a tick at each ten. Beads mean repetitions only. No gloss, bounce or sound.

**Touch rules**
1. Counts on release anywhere in the zone, each finger separately, ignoring travel over 40 px. It never waits for an animation.
2. Light haptic per count, medium at each ten, heavy at the last.
3. **Settle**: after the last repetition the zone shows a tick and ignores touches until none has arrived for 700 ms (350 ms for a one-time dhikr); every extra touch restarts the wait. Then the page moves on. Touches during the page turn do nothing.
4. With «الانتقال التلقائي» off, or a screen reader on, the page stays; the label becomes «المس للانتقال» and the next tap moves on. The same happens on returning to a finished dhikr.
5. «تراجع» takes one repetition off the dhikr on screen and stops at zero. It cancels a pending move. It never crosses to another dhikr.
6. Swiping moves without counting, and nothing is marked as missed. Every dhikr keeps its own count.
7. Tapping the text does nothing.

**List of the set** (sheet): titles with a tick or a partial count; tap to go there. This is the non-swipe way to move.
**Reading options** (sheet): text size in five steps with the leaf visible behind it, automatic move, «البدء من جديد».

**End page.** «تمّت أذكار المساء», «تقبّل الله منا ومنكم», the next set of the day if there is one, then «العودة إلى الأذكار» and «البدء من جديد». Its buttons ignore touches for the first 700 ms. Reaching it marks the set finished.

**Screen awake** while the session is open, released on leaving, in the background, and after five minutes without a touch.

**Landscape**, and any window wider than tall and under 500 px high: leaf and zone side by side, zone 40% wide on the end side.

### 5.5 Source sheet
Opens from the source line. One row per distinct reference with its role: «الحديث», «نص الذكر», «الفضل», «الآية». A hadith row opens the app's hadith page; a verse row opens the mushaf at that ayah. Below: share and copy.

The full hadith is **not** available offline unless the book was downloaded: the bundled books are a search index without vowels. The row uses the existing lookup (cache, then API), shows progress, and on failure shows the app's existing network message. The reference, virtue and note are always readable offline.

### 5.6 Progress
Per set: position, count per dhikr id, finished flag, last touch. Saved on every tap.

Progress is **fresh for 12 hours after the last touch, one hour for after-prayer**; after that the set starts clean. There is no calendar day in the rule, so a sleep set begun at 23:50 survives midnight, and after-prayer adhkar are ready again for the next prayer. **[call]**

### 5.7 Home
- Quick access gains «الأذكار» and becomes three columns, two full rows.
- Under the prayer list: one row for the current set with «وقتها الآن», or «٤ من ١٢» when a place is saved. It opens the session directly and is hidden once that set is finished.
- Home shows neither while no location is saved, as with every quick-access tile today. Unchanged here, and raised in the pull request.

### 5.8 Favourites and search
Favourites: newest first, with an empty state that says how to add one. Search: titles, texts (including verses) and category names, with the app's Arabic normaliser. A dhikr that appears in several sets with identical text is listed once per set, with the set named.

## 6. Architecture

```
lib/features/adhkar/
  domain/entities/      dhikr.dart, adhkar_category.dart, set_progress.dart
  domain/repositories/  adhkar_repository.dart
  domain/usecases/      get_adhkar.dart, search_adhkar.dart
  domain/adhkar_moment.dart
  data/                 datasources/, models/, repositories/
  presentation/cubit/   adhkar_catalog, adhkar_progress, adhkar_prefs, adhkar_day
  presentation/pages/   hub, category, favourites, search, reading, session
  presentation/pages/widgets/, presentation/utils/
  adhkar_di.dart
```

- **`SetProgress`** is a pure value: `count`, `undo`, `moveTo`, `finish`, `isFresh(now)`. All counting rules are testable without a widget.
- **`SettleGate`** is a small presentation class with an injected timer that owns touch rule 3, so the momentum rule has its own tests.
- **Cubits**: `AdhkarCatalogCubit` (loads once), `AdhkarProgressCubit` and `AdhkarPrefsCubit` (`HydratedCubit`; favourites, text size, automatic move) are app-wide because Home, hub and readers share them. `AdhkarDayCubit` is a factory for the hub: today's cached times through the existing `GetCachedPrayerDays`, and the current prayer. It recomputes on resume.
- Home already knows the current prayer (`PrayerCountdownCubit`), so its row uses that and the shared `adhkarFor(PrayerName)`.
- Reuse: `AppScreenAppBar`, `IconChip`, `AppSectionHeader`, `SurfaceCard`, `AppSettingsTile`, `ActionButtonsRow`, `AppListSkeleton`, `AppRetryMessage`, `ScreenWake`, `normalizeArabic`, `toLocalized`, `surahDisplayName`, `getHadithBooks`, `MushafArgs.focus`, `share_plus`.
- Two extractions so nothing is written twice: opening a hadith by number (now private in `bookmarks_page.dart`) and a verse without its basmala (now in `ayah_share`).
- Not `PrettierTap` for the zone: it waits 120 ms and has its own haptic.
- Errors: the repository maps a broken asset to a `Failure`; hub and lists show `AppRetryMessage`. Unknown keys in saved progress are ignored.

## 7. Accessibility

- The zone is one node: button, label = dhikr title, value «٣٧ من ١٠٠», tap action, increase action. The strand is excluded. A screen reader hears the last repetition and the end of the set, not every count.
- Reading order: position, text, virtue, note, source, favourite, undo, zone.
- Text contrast at least 4.5:1, zone edge and beads 3:1, targets at least 48 px (chips keep the app's 38 px with their existing look).
- Reduced motion: beads and pages change without animation.

## 8. Testing

Content test (section 4); units for `SetProgress`, freshness, `adhkarFor`, search, `SettleGate`; cubit persistence; widget tests for the momentum rule, undo limits, no-time rail, 360 px width, 1.3× text, landscape, both languages; the existing router, `PendingS` and typography ratchet tests stay green. Then the Android emulator, with screenshots in the pull request.

## 9. Left to the builder

Bead sizes and sag, icon per category, exact spacing, sheet heights.
