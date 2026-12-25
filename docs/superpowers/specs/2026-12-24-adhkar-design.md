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

`assets/json/adhkar.json`: 16 categories, 149 items.

- **Sets** (counted, in a fixed order): morning, evening, afterPrayer, sleep, waking, tasbih.
- **Occasions** (read, not counted): travel, home, mosque, prayer, distress, illness, night, nature, comprehensive, quranDuas.

```json
{"id":"morning","title":{"ar":"…","en":"…"},"items":[
  {"id":"morning-asbahna","title":{"ar":"…","en":"…"},
   "text":"…"  |  "quran":[[112,1,4]], "skip":3,
   "count":1,
   "source":{"book":"sahih-muslim","hadith":"6908"},
   "wording":{"book":"…","hadith":"…"},
   "virtue":{"text":"…","source":{"book":"…","hadith":"…"}},
   "note":{"ar":"…","en":"…"}}]}
```

- Exactly one of `text` and `quran`. Qur'anic items carry references only; the words come from the bundled `quran` package.
- `source` is the hadith that establishes the practice. `wording` appears only when the words come from another hadith. `virtue.source` appears only when it differs from `source`. A Qur'anic du'a may have no hadith at all.
- `skip` is the number of leading words in the first verse that come before the du'a («فتبسم ضاحكًا من قولها وقال …»). The leaf shows those words in muted ink; list rows, search, share and copy start after them.
- `note` holds what a reader must know to use the text correctly, for example that «أو قال» in the istikhara du'a is the narrator's.

**Rules, enforced by a test that reads the real assets**
1. Each `text` and `virtue.text`, with vowels removed and letters normalised, is contained in its cited hadith.
2. One exception, named in the test. Muslim 6908 gives the evening du'a «أمسينا وأمسى الملك لله» with a narrator's aside in the middle, and says he said it in the morning too. The test removes the aside and finds `evening-amsayna` whole; then it swaps the time words of `morning-asbahna` and expects the same text. **[call]**
3. Every verse with narration names the word its du'a starts at.
4. Ids are unique and permanent (favourites and progress store them), counts positive, books among the seven bundled, verse ranges valid, Arabic text vowelled, notes in both languages.

**No grade is shown in this feature. [call]** The bundled `s` field marks 3,937 of 3,956 Tirmidhi hadiths and all 6,293 Mishkat hadiths as sahih, including some whose own text calls them weak. The reference is shown; the grade is not claimed.

**Left out on purpose [call]**: well-known items whose text or grading could not be established from the bundled books, among them morning and evening Ayat al-Kursi, «رضيت بالله ربًا», «حسبي الله» seven times and «اللهم عافني في بدني». The pull request lists them for the owner, and one muted line at the foot of the hub tells readers: «يضم هذا القسم ما أمكن توثيقه من كتب الحديث في التطبيق، وقد لا ترد فيه أذكار مشهورة».

## 5. Screens

### 5.1 Hub, «الأذكار والأدعية» (`/adhkar`)
App bar with search and favourites. Then:

```
الفجر  ٥:١٣  o  أذكار الاستيقاظ
             ✓  أذكار الصباح               تمّت
العصر  ٢:٥٥  ●  ┌ أذكار المساء      وقتها الآن ┐
             |  │ first line, dhikr at the place│
             |  └ ٤ من ١٢            [متابعة]  ┘
العشاء ٦:٤٥  o  أذكار النوم

أذكار بعد الصلاة                بعد كل صلاة
التسبيح والاستغفار               في أي وقت

أدعية لكل حال
السفر              البيت والطعام واللباس
… two columns
```

- **Day rail**: the four timed sets on the day's prayer times. The current one opens into a card with the dhikr at the saved place (the first one when none is saved) and one button: «متابعة» when a place is saved, «البدء» otherwise. Every row opens its set.
- **Current set** by the last prayer time that has passed: Fajr and sunrise → morning; Dhuhr → none; Asr and Maghrib → evening; Isha, or before Fajr → sleep.
- **Any time**: after-prayer adhkar and tasbih, openable always. After-prayer reads «وقتها الآن» for the first hour after each of the five prayers.
- **States of a set**: untouched (no wording), in progress («٧ من ١٢», current or not), finished (tick and «تمّت»). A finished current set keeps its row and opens no card.
- **No prayer times known**: the same rail with prayer names, no times and no current card. Never a guessed window. Rail times follow the app's 12 or 24 hour setting.
- **Occasion index**: icon and name in two columns; one column when text scale is above 1.3.

### 5.2 Occasion list (`/adhkarCategory`)
Rows of title and first line, one per du'a, at least 56 px. Tapping opens the reading screen at that du'a. Favourites and search results use the same rows with the category name added. A list was chosen over a swipeable strip of names because the Qur'anic category has 21 entries.

### 5.3 Reading a du'a (`/adhkarReading`)
The leaf (5.4) in a horizontal pager over the list it was opened from. A count above one is written in words («سبع مرات»). The foot has three buttons: favourite, share, copy.

### 5.4 Session reader (`/adhkarSession`)
```
| >        ٤ من ١٢               ≡ أ |  list of the set, reading options
|        أذكار المساء                |
|                                    |
|            the dhikr               |  leaf: scrolls alone
|   ____                             |
|   virtue, then note                |
|------------------------------------|
| صحيح مسلم ٦٩٠٨ ‹      ♡   ↶ تراجع |  48 px, 8 px above the zone
|====================================|
|            ٣٧ من ١٠٠               |  counting zone, full width, 184 px
|   ooooo  ----   *********          |  the strand
|            العدّ باللمس            |
```

The pager holds the leaves and, last, the end page. The source row and the zone sit outside the pager and act on the page at rest.

**Leaf.** Dhikr in Scheherazade New at 40, 34 or 28 px by length (up to 4 words, up to 16, longer) × reader step × system text scale, with the system scale capped at 1.3 for the dhikr only; title, virtue and note follow the system scale in full. Reader steps: 0.85, 1.0 (default), 1.2, 1.4, 1.6. Centred up to 30 words, start-aligned beyond. The title appears only when the text does not already begin with it. Verses sit in ﴿ ﴾ with ayah marks and never repeat the basmala. A fade at the lower edge shows that more text follows.

**Counting zone.** Same height on every dhikr: 184 px, or 30% of the available height when that is smaller, never under 96. Edge line in `secondary` (3:1). It holds «٣٧ من ١٠٠» (before the first count, the number of times in words: «ثلاث مرات»), the strand and a permanent label: «العدّ باللمس», «لمسة بعد القراءة» for a one-time dhikr, «لمسة للانتقال» when finished.

**Strand** (the memorable element). One bead per repetition on a sagging line, with a gap under the thumb. A tap carries one bead across. Waiting beads are outlined, counted ones filled in primary ink. Up to 4 beads are large; more are small and run off both edges, with a tick at each ten. Beads mean repetitions only. No gloss, bounce or sound. (One reviewer proposed dropping the long strand because the number already says it. Kept: both design judges named it the strongest part, and it is one cheap painter.)

**Touch rules**
1. Counts on release anywhere in the zone, each finger separately, ignoring travel over 40 px. A release counts only if that finger went down while the zone was accepting touches for the same dhikr. It never waits for an animation.
2. Light haptic per count, medium at each ten, heavy at the last.
3. **Settle**, after the last repetition: the zone shows a tick and ignores touches. When the next page is a one-time dhikr or the end page, it waits until no touch has arrived for 700 ms (350 ms if the finished dhikr was itself one-time), and every extra touch restarts the wait. When the next dhikr is repeated and not yet complete, the wait is a fixed 400 ms, so a run of 33, 33, 34 never stalls. Then the page moves on (to the end page when that was the last incomplete dhikr of the set, wherever it sits), and a double light haptic says the new dhikr accepts touches.
4. With «الانتقال التلقائي» off, or a screen reader on, the same wait runs, the page stays, and the next new tap moves on. A finished dhikr the reader returns to behaves the same way: a tap turns the page at once, and the new page then ignores the zone until no touch has arrived for 700 ms, so tapping on cannot complete it unread.
5. «تراجع» takes one repetition off the dhikr on screen and cancels a pending move. If that dhikr is at zero and was reached by an automatic move, it goes back one page and takes off that dhikr's last repetition. One step only. Otherwise, at zero, it is disabled.
6. Swiping moves without counting, and nothing is marked as missed. Every dhikr keeps its own count.
7. A swipe, a choice from the list, opening any sheet, leaving the page or going to the background cancels a pending move. From the start of a drag until the page rests, the zone ignores touches.
8. Tapping the text does nothing.

**List of the set** (sheet): titles with a tick or a partial count; tap to go there. This is the non-swipe way to move.
**Reading options** (sheet): text size in five steps with the leaf visible behind it, automatic move, «البدء من جديد». Restarting asks first when any repetition is counted. Changing the size keeps page and count.

**End page.** Reaching it finishes the set when every dhikr is complete, or when none was counted (someone reading along and counting on their fingers).
- Finished: «تمّ بحمد الله», the set's title below, the current set if it is another unfinished one, «العودة إلى الأذكار», «البدء من جديد».
- Otherwise: «وصلت إلى آخر الأذكار» with «متابعة ما بقي», which goes to the first incomplete dhikr.
- Its buttons ignore touches for the first 700 ms. «العودة إلى الأذكار» pops when the hub opened the session and otherwise replaces it with the hub. The next set replaces the session.

**Screen awake** through `ScreenWake.hold(this, …)`: held from opening the session and from every touch; released five minutes after the last touch, in the background and on leaving. **[call]** A page opened over the session (the full hadith) keeps the hold for the rest of those five minutes, since it is being read too.

**Landscape**, and any window wider than tall and under 500 px high: leaf and zone side by side, zone 40% wide on the end side.

### 5.5 Source sheet
Opens from the source line. One row per distinct reference with its role: «الحديث», «نص الذكر», «الفضل», «الآية». A hadith row opens the app's hadith page; a verse row opens the mushaf at that ayah. Below: share and copy.

The bundled books are a search index without vowels, so the full hadith comes from the existing lookup: cached pages or a downloaded book, otherwise the API. The row shows progress. A failure shows its message **inside the sheet**, under the row, and another tap retries. A lookup that finds nothing says the text is not available. The reference, virtue and note are always readable offline.

### 5.6 Progress
Per set: id of the current dhikr, count per dhikr id, `finishedAt`, last touch. Saved on every count, undo and move.

- **Fresh for 12 hours after the last touch, one hour for unfinished after-prayer**; after that the set starts clean. A finished set is fresh for 12 hours after it was finished, so looking at it again does not renew it. There is no calendar day in the rule, so a sleep set begun at 23:50 survives midnight. **[call]**
- After-prayer counts as finished for display while `finishedAt` is at or after the last prayer's time, so finishing at 12:20 does not bring it back at 13:20. Without prayer times it shows as finished for one hour, then starts clean.
- One owner: `AdhkarProgressCubit` drops stale progress on start, on resume, when a session opens, and before every change: a tap that finds stale progress drops it and counts nothing. An open session whose progress was dropped returns to its first dhikr.
- **A place is saved** when progress is fresh, unfinished, and a count is above zero or the current dhikr is not the first.
- Opening a set that shows as finished opens its end page, with «البدء من جديد». After-prayer starts clean once the next prayer has entered, finished or not, and a finished tasbih always does, because they are repeated. Any count or undo clears `finishedAt`, so counting in a set finished by reading reopens it; completing the last incomplete dhikr finishes it again.

### 5.7 Home
- Quick access gains «الأذكار» and becomes three columns, two full rows, at today's tile height.
- Under the prayer list, a card with up to two rows, each opening its set:
  1. «أذكار بعد الصلاة» for the first hour after each prayer, until finished for that prayer.
  2. The current set until it is finished, with «وقتها الآن» or its place («٧ من ١٢»), then any other timed set in progress. The first two rows that apply are shown, and no card when none does. The current set comes first so that a set left half way at night never hides the morning adhkar.
- The card holds its height while the catalogue loads, when a row can apply.
- Quick access also appears under the location card and under the prayer-times error card. Today a reader who declines location cannot reach any section, and adhkar need neither. **[call]**

### 5.8 Favourites and search
Favourites: newest first, with an empty state that says how to add one. Ids missing from the catalogue are hidden and kept in storage. Search: titles, texts from the du'a's first word, verses and category names. Query and index drop apostrophes, turn everything else that is not a letter, mark or digit into a space, then go through `normalizeArabic`, so «سبحان الله والحمد لله» finds a text with commas and "dua" finds "Du'a". A dhikr in several sets is listed once per set, with the set named.

## 6. Architecture

```
lib/features/adhkar/
  domain/entities/      dhikr.dart, adhkar_category.dart, set_progress.dart, adhkar_moment.dart
  domain/repositories/  adhkar_repository.dart
  domain/usecases/      get_adhkar.dart, search_adhkar.dart
  data/                 datasources/, models/, repositories/
  presentation/cubit/   adhkar_catalog, adhkar_progress, adhkar_prefs, adhkar_moment
  presentation/pages/   hub, category, favourites, search, reading, session
  presentation/pages/widgets/, presentation/utils/
  adhkar_di.dart
```

- **`SetProgress`** is a pure value holding every counting rule: `count`, `undo`, `moveTo`, `finish`, `restart`, freshness. `count` never passes the target and says whether it was an ordinary, tenth or last repetition, or nothing. Haptics, settle and semantics all follow from that one answer; touch, tap action and increase action share one path.
- **`SettleGate`** is a small presentation class that owns touch rules 1, 3 and 7, so the momentum rule has its own tests. The session page's state owns only it and the `PageController`.
- **Cubits.** `AdhkarCatalogCubit` (loads once), `AdhkarProgressCubit` and `AdhkarPrefsCubit` (both `HydratedCubit`; the second holds favourites, text step, automatic move) are app-wide in `main.dart`, because Home, hub and readers share them. `AdhkarMomentCubit` is a factory: today's cached times through `GetCachedPrayerDays`, re-read every minute and on resume, compared by value, so it emits when the prayer, the hour after it or the times change. Home does not lend its countdown: after Isha it already holds tomorrow's times.
- **Persistence**: `fromJson` never throws and never returns null. It reads field by field and skips only what is malformed, because hydrated_bloc writes the fallback over the stored value at once. Position is a dhikr id; a missing id falls back to the first incomplete dhikr.
- **Verses become words once**, in the repository, so list, search, share and leaf cannot disagree about the basmala.
- **Home** gets one widget, `CurrentAdhkarCard`, which knows nothing about Home. Rows select only their own set.
- **Routes**, all through `_fadePage`: `/adhkar`, `/adhkarFavourites`, `/adhkarSearch` (no extra); `/adhkarCategory` (category id); `/adhkarReading` (dhikr ids, index; the bar names the category of the du'a on screen); `/adhkarSession` (category id, whether the hub opened it, and the moment it was opened at, so the end page can offer the current set).
- **Shared changes**: `verseWithoutBasmala(surah, ayah)` in `basmala_helpers.dart`, with `ayahVerseText` calling it; `hadithBookTitle` replaces four private copies of the same lookup (the hadith itself comes from the existing `GetHadithByNumber`); `TextStyle.sized()` in `typography_styles.dart` for runtime sizes; `AppScreenAppBar` titles get one line with ellipsis so two trailing chips fit at 360 px.
- **Strings**: `PendingS` and both ARB files, keys `adhkar_*`.
- Not `PrettierTap` for the zone: it waits 120 ms and has its own haptic.
- Errors: the repository maps a broken asset to a `Failure`; hub and lists show `AppRetryMessage`.

## 7. Accessibility

- The zone is one button node. While counting: label = dhikr title, value «٣٧ من ١٠٠», `increasedValue` «٣٨ من ١٠٠», tap and increase both count one. When finished: value «تمّ», hint «لمسة للانتقال», tap moves on, no increase action. The strand is excluded.
- A screen reader hears the last repetition, the new position and title after every move, and the end of the set; never every count. One live region says them, because Android does not support announcements. After a move, accessibility focus goes to the dhikr's text, or to the title of the end page.
- Reading order: position, text, virtue, note, source, favourite, undo, zone.
- Text contrast at least 4.5:1, zone edge and beads 3:1, targets at least 48 px, except the app bar chips, which stay the app-wide 38 px.
- Reduced motion: beads and pages change without animation.

## 8. Testing

Content test (section 4); units for `SetProgress`, freshness, the current set at 00:30, 03:00 and after Asr, search with punctuation, `SettleGate`; persistence with one malformed entry beside a good one; widget tests for momentum after ×100, a finger held across the page turn, a swipe during the settle, undo limits, both end pages, the no-time rail, 360 px width, 1.3× text, landscape, both languages; Home with the card, without a location and with a failed load. The router, `PendingS`, typography ratchet and `home_view` tests stay green. Then the Android emulator, with screenshots in the pull request.

## 9. Left to the builder

Bead sizes and sag, icon per category, exact spacing, sheet heights.
