# الفرقان: app design system and experience

**Date:** 2026-12-25. **Status:** proposal for the owner's review; nothing is built. **Scope:** brand, design system, information architecture, and 63 screens, sheets and system surfaces (153 phones).
**Live page:** https://claude.ai/artifact/KeeEZFXzRCpLEv9oDPZ58M (private until shared). It shows everything here with a light, dark and sepia switch.

The design starts from what the app does, not from how it looks today. The code, the specs, the ARB files and the open `feature/adhkar` branch were read for behaviour only; no screenshot, theme file, widget styling or earlier mockup was opened. The mushaf page art is fixed content, and the design frames it.

## 1. Decisions to review first

1. **The look: ink, paper, one line, one dot.** It drops every colour people expect from an Islamic app. That is the point, and also the risk. Look at it for a few days before you decide.
2. **Red means "now" and nothing else.** So errors are amaranth, and no badge or alert is ever red.
3. **Four tabs: اليوم، المصحف، الأذكار، الحديث.** The app has no tabs today. Prayer times and settings stay one level down.
4. **The splash falls from about seven seconds to under one.** The slogan «اقرأ، تعلّم، احفظ» and the setting «شاشة البداية» go away.
5. **First run is three steps, not six.** Appearance moves to settings and follows the phone. «ليس الآن» on the adhan step now really means no alerts; today it leaves the adhan on for five prayers.
6. **A city can be chosen by hand.** You had ruled this out. Without it, someone who refuses location never gets prayer times.
7. **Sunrise is not "the next prayer".** And between sunrise and Dhuhr no prayer is current. A question of fiqh wording worth a scholar’s look, together with العشاء lasting until Fajr on screen.
8. **The countdown shows minutes.** Seconds appear only in the last ten minutes.
9. **The mushaf page is drawn 338 wide.** About 2% smaller than it could be, so that it never moves when controls open.
10. **The tap rule stays, the ayah bar changes.** Tap shows controls, a long press opens the ayah, as you decided. Share is now in the first level and copy is new.
11. **Themes: four become three and "automatic".** Light, dark, sepia. The two slate themes map to light and dark. Papers keep their six names and gain تلقائي.
12. **The strip loses 16 tint options for three looks.** Seven highlights, five backgrounds and four markers become automatic, light, dark. Some users will miss them.
13. **A hadith book opens on its contents.** And a kitab reads as running text. Counts shown are the true ones, for example ٧٢٧٦ in al-Bukhari and not ٧٥٦٣.
14. **Grades stay small.** The source marks nearly everything صحيح, and it maps unknown grades to ضعيف. A scholar should check it before it is shown at all.
15. **The logo on shared images.** Drawn small as a proposal. Today nothing the app shares carries its name.
16. **Reading pages have no tabs.** The mushaf, a counting session, a kitab, one hadith and one du’a use the whole screen. The dock of the text takes the place of the tabs.
17. **Saved hadith leave أماكني.** They live under الحديث only, and saved adhkar under الأذكار. أماكني keeps the three فواصل and the saved ayat.
18. **No previous and next page buttons.** A swipe turns the page. The two buttons return by themselves while a screen reader or a switch control is on.
19. **Contact is hidden in عن التطبيق.** There is no address in the project. Give one and the row appears.
20. **Three font files, about 1.7 MB.** Kufam, Fustat and Scheherazade New, all under the Open Font License.
21. **A new surah header shape.** Chosen by the owner from a picture on 2026-12-25: a wide name plate with half-circle ends, a large eight-petal rosette touching it on each side, then a crescent and an almond shape, in one thin line. It is the only change to the printed page art, and the header keeps its height so no line moves.

## 2. What the app does

Read from the code at `main` a6011116 and `feature/adhkar` c8786ba3, then checked by a second pass that listed every route, sheet, dialog, snackbar, state, failure, setting, permission and notification: 79 surfaces.

| Feature | What people can do | Reached from | Data and states | Connects to |
|---|---|---|---|---|
| Mushaf reader | Read 604 pages by page or by scroll; tap shows controls, a long press opens an ayah; six papers, dimming, keep screen on; landscape always scrolls | Today, index, places, search, recitation notification, adhkar source | Page art in two alpha layers plus bounds, bundled, offline. Loading, page failed, first-open hint, jumped here | Playback follows the page; tafsir, ribbons, share start here |
| Mushaf index | Browse 114 surahs, 30 ajza, 604 pages; play or download a surah | Today | Bundled. No failure state today | Reader, player, downloads |
| Three named ribbons (الفواصل) | Place, move, go, rename, undo: الورد، الحفظ، المراجعة | Ayah bar, page head, margin flag, أماكني | On the device. Not placed, placed, write failed | Reader, أماكني |
| Saved ayat | Save, remove with undo, open, share; no limit | Ayah bar, أماكني | On the device. Empty, loading, failed (shown as empty today) | Reader, share |
| Last read | Saved by itself 0.8 s after a page change; guarded after a jump (20 s or a page turned by hand) | Today, index, أماكني | One record: page, sometimes ayah | Today, reader |
| Tafsir al-Muyassar | Preview, full text, previous and next ayah | Long press on an ayah | Fetched a page at a time, then kept. Loading, failed, offline | Reader, share. Licence for bundling is unresolved |
| Recitation | 17 voices, six speeds, repeat of an ayah or a passage 1 to 99 or endless, range, follow the page, background audio, media controls | Reader, index row, ayah bar | One file per ayah, fetched whole, kept for ever. Waiting, failed, interrupted, offline | Reader highlight, last read, adhan pauses it |
| Surah downloads | Download, cancel, delete, retry, per reciter | Index row, player, hint | Not downloaded, downloading, downloaded, failed | Player, offline listening |
| Ayah sharing | Image, video with recitation (1 to 10 ayat, 60 s), text; tafsir and paper options | Tafsir panel, saved ayah menu | Preparing, encoding with cancel, too long, failed | Reciter, tafsir, papers |
| Hadith books | 7 books, 40,465 hadith, 368 kutub; whole-book download | Today | From an API by pages of 100, kept as read. Loading, page failed, offline | Hadith page |
| Hadith list, filters, search in a book | Grade and kitab filters, Arabic and English search | A book | Bundled Arabic index for search; wording from cache or API | Hadith page |
| Hadith page | Previous, next, save, share as text, translation | List, search, hadith of the day, saved, adhkar source | Grouped numbers, long texts up to 8,961 letters | Saved hadith in أماكني |
| Hadith of the day | One from al-Bukhari or Muslim | Today | Needs a connection once a day; hidden when it fails | Hadith page |
| Adhkar (PR 28, merged) | 16 categories, 149 texts with sources; counted sets, occasions, favourites, search, copy, share | Today, hub | Bundled. Progress kept 12 hours. Due sets follow the prayer times; none without them | Prayer times, hadith page, mushaf |
| Prayer times | Six times, next prayer, Hijri date; 14 methods, two Asr schools | Today, alerts page | Aladhan by month, 1 to 2 months kept. First fix, stale, failed, offline | Alerts, strip, adhkar |
| Prayer alerts | Per prayer: adhan, tone, vibrate, silent; ring in silent mode; a reminder 1 to 60 minutes before | Settings, first run | Android arms 7 days and rolls on; iPhone stops after 6 to 12 days unopened | Times, recitation, reliability |
| Pinned strip (Android) | Compact or expanded, countdown, tints | Alerts page | Drawn by the system from fixed layouts | Times, alerts |
| Alert reliability | Checks permission, exact alarms, battery, Xiaomi steps; test adhan; notices a missed or late alert | Status line, missed-alert sheet | Working, needs action, cannot tell | Alerts, system settings |
| Location | One saved place, silent refresh, changes after 20 km | First run, today, qibla | Not asked, denied, blocked, service off, no fix | Times, method, qibla |
| Qibla | Direction, bearing, distance; aligned within 5 degrees | Today | Works offline from the saved place. Calibrate, no sensor, no place | Location |
| Search | Five separate searches with different powers | Index, reader, book, kitab picker, adhkar | Mostly in memory | Everything |
| First run | Six steps with permissions | Splash | Step not remembered | Settings, location, alerts |
| Splash | A sequence of about 7 seconds on every cold start | Launch | Cannot be skipped; a storage failure leaves a blank screen | First run, today |
| Settings | 23 stored preferences, two languages | Today, books | On the device | Everything |

**Missing from the brief's list, found in the code:** offline surah downloads, saved hadith, hadith of the day, last read with its jump guard, the surah-start actions on the basmala, the return-to-page notice, follow and stop-following during recitation, dimming inside the reader, the long-press setting, the missed and late alert sheets, the upgrade sheet, the test adhan, the calculation method and Asr school, the media controls, and English as a second language.

**What gets in people's way today, and what the design does about it**

- Without a location, or when times fail, Today offers no way to the mushaf, hadith or settings. Now only the prayer block changes; the rest stays.
- The splash takes about seven seconds on every cold start. Now under one.
- Leaving the reader hides every control for a running recitation. Now a mini player follows.
- Five searches cover five different things. Now one field covers all.
- Opening any surah from the index overwrites the last place. Now only reading does.
- A placed ribbon can never be removed. Now it can, with undo.
- «لاحقًا» on the alerts step leaves the adhan on for five prayers. Now «ليس الآن» means no alerts.
- The status line says «التنبيهات تعمل» when it cannot tell. Now it says it cannot tell.
- Saved places that fail to load look empty. Now the screen says nothing was lost.
- Hadith counts are wrong for five of seven books. Now they come from the index.
- The privacy text says the location is never shared, while rounded coordinates go to two services. Now it says so.
- Screen readers cannot read or pick an ayah on the page. Now each ayah is a named element over the art.

## 3. Approach

Three ways were open. **Keep the structure and restyle it:** cheapest, but the gaps above are structural. **Rebuild around the mushaf alone:** beautiful for readers, wrong for people who open the app for the time. **Start from the four daily reasons to open the app and give each a tab, with one visual language under all of them:** more work in the shell, and the only one that fixes the gaps. The third was chosen.

### Directions explored

Four visual worlds were built on the same four screens and scored by two judges, out of 80. I leaned to A before judging, and did not tell them. Both judges chose B on evidence: the strongest contrast, the only one that survives large text, sepia and six papers, and the only one whose identity is Arabic writing itself. The final takes B and grafts the best parts of the others.

| Direction | Score | Verdict |
|---|---|---|
| A. الخيط, the thread of dawn | 54 of 80 | Indigo and dawn light. Kept: the letter on a line, the plain wording of now and next, the ribbon flag. Lost: a column that eats a third of the screen. |
| B. النقط, ink and dots | 68 of 80, base of the final | Black Kufic, bare paper, colour only in dots. Fixed: one red dot, not many; flags instead of private dot codes; a redrawn wordmark. |
| C. الرحل, the folding stand | 59 of 80 | Walnut and bone. Kept: the real mushaf lines in «متابعة القراءة», the full-width counting zone, tafsir that pushes instead of covering. Lost: brown gloom and a puzzle-piece joint. |
| D. الصف, the row | 52 of 80 | Carpet wine and teal. Kept: prayer rows, and the due adhkar beside the current prayer. Lost: loud before dawn, and stitches as costume. |

### Screen structures explored

Eight screens were explored in three different structures each, then scored by three judges (daily use, craft and Arabic, Flutter build and data) out of 60.

| Screen | V1 | V2 | V3 | Decision |
|---|---|---|---|---|
| اليوم (Today) | Name and line: 49 (base). Answers everything on one screen. | The day as rows: 50. Best for large text, but it is a timetable. | Mushaf first: 40. The prayer becomes small print. | V1 is the base for all three judges, although V2 scored one point more: V2 repeats المواقيت. V2’s rows return when text is large, and V3’s ribbon row and compact band were added. |
| القراءة (Reading) | The page alone: 49 (base). Clear dock, but the page jumps on every tap. | The mushaf line: 38. Beautiful, and it hides two lines of Quran. | One slot: 45. The page stays still; its labels were too small. | A split vote. V1 has controls you can read, V3 has a page that never moves. The final does both: the page is drawn 2% smaller, which leaves room for one permanent slot tall enough for labelled actions. V2’s line of thirty juz moved into الفهرس. |
| المشغّل (Listening) | The sheet: 51 (base). Works from every tab, says its values. | The page stays: 38. Only useful inside the reader. | For memorising: 38. A great tool, the wrong default. | V1 everywhere. V2’s touch-the-page range works inside the reader. V3’s counted repeats and its pause to repeat aloud live in التكرار. |
| المواقيت (Prayer times) | Rows: 54 (base). Found in one scan. | The day to scale: 36. True and poetic, slow to read. | The month: 34. For planners, not for now. | V1, with V3’s month behind the calendar and V2’s two moments in the alert sheet. |
| الحديث (Hadith) | Books and contents: 49 (base). You always know where you are. | Running text: 43. The best way to read. | One at a time: 43. The best single page. | V1’s structure, V2’s running text in place of the list, V3’s hadith page. A list was dropped because a three-line preview shows only narrators. |
| الأذكار (Adhkar) | Time, then count: 54 (base). A target that cannot be missed. | On the day line: 42. Repeats اليوم; undo beside the count. | Text first: 39. An invisible counting area. | V1. One-time adhkar take V2’s short bar so their text, virtue and source fit. |
| البحث (Search) | Answer, then groups: 53 (base). A query becomes an action. | Scope first: 41. Can hide the answer. | Before typing: 36. Two input systems at once. | V1, with recents from V2 and the surah and ayah pad from V3, opened by a button. |
| البداية (First run) | Three words: 56 (base). One question, one place to press. | One page: 42. Easy to skip without knowing the cost. | Straight in: 42. Too much on the first screen. | V1, the clearest win. Skipped questions wait as one quiet row on اليوم, from V3. |

## 4. Brand

**Name.** الفرقان (Al-Furqan). Keep the name. It is one of the Quran’s own names, it is short, it is already on people’s phones, and its meaning gives the identity its whole idea: الفرقان is what tells one thing from another. In Arabic writing that job belongs to the dot. One dot makes ف, two make ق. In the earliest mushafs a small coloured dot told the reader how to sound the letter. So the brand is ink and one dot.

**World.** الحبر والنقطة, ink and the dot. Four rules make the look: one big name per screen; one line, thick where it is past and thin where it is ahead; one red dot that means "now"; colour only where it has a job.

**Logo.** The final mark is one letter: a ف in the middle of a word, sitting on a line that runs through, with its dot. It says the name, it is the day line with "now" above it, and it still reads at 24. The wordmark is drawn, not typed: heavy flat Kufic, one ف used in both, ق with its two dots.

- Construction, on a 200 square: line 26 thick from edge to edge at y 126; letter 72 wide with a domed head and a closed 24 by 22 counter; dot radius 15 centred at y 38. Clear space: one dot diameter. Smallest size 24.
- Wordmark: 26 thick strokes on the same baseline; the dots are always the "now" red on light and its lighter form on dark. Beside other red, print the dots in ink.
- App icon: the line runs off both edges. Light: white ground, ink, red dot. Dark: ink ground, vellum letter, light red dot. Themed (Android) and tinted (iOS): one colour. Status bar icon: the letter and line in one colour, no ground.
- Never: a crescent, a mosque, a pattern, a gradient, the letter without its line, the dot in another colour.

**Marks that lost.** The ring on a thread. The idea of the line came from here. A perfect thin ring reads as a sunrise or a person before it reads as ف. The folding stand. A rehal seen from the side. At 48 it is an X with leaves, and it says nothing of the name. The woven letters. Kufic built from paired threads. The gaps fill in when small, and the last ن reads as ت.

**Splash.** The OS launch screen shows the mark on the page colour. The first Flutter frame matches it, then the line completes from the right (420 ms) and the dot lands (260 ms). Work starts at once and never waits for it. Reduced motion shows the last frame.

**Voice.** Says what is true, in few words, and stops. Names the thing: «نُقل فاصل الورد إلى الكهف ١٠», not «تم بنجاح». Never praises, counts days, hurries or scolds the reader. Gender-neutral nouns instead of commands: «متابعة القراءة».

## 5. Colour

| Material | Why it is here |
|---|---|
| Ink (الحبر) | Text, solid buttons, the line. A warm black, the colour of iron-gall ink, softer than pure black on a white page and at 17:1 still the strongest reading contrast. |
| Vellum (الرَّق) | The paper of the sepia theme. The light theme uses a white with only a trace of warmth, so the app does not look like an old-book costume; real warmth is a choice the reader makes. |
| Cinnabar (الزنجفر) | Red marked the vowels in the first mushafs: what to sound now. Here it means only "now": the time on the day line, the ayah being recited, the repetition you are on. |
| Verdigris (الزنجار) | The green of the same manuscripts. It is the flag of الورد, and the "working" notice. |
| Orpiment (الزرنيخ) | Manuscript yellow, darkened to an ochre so it holds 3:1 on every light paper. The flag of الحفظ, and the "attention" notice. |
| Lapis (اللازورد) | Manuscript blue. The flag of المراجعة, and the keyboard focus ring. |
| Amaranth (العنبري) | Errors and destructive actions. It leans to purple on purpose, so an error can never be mistaken for the red dot, and it always comes with an icon and words. |

### Primitive tokens

| Name | Steps |
|---|---|
| `hibr` | 0 `#FFFFFF` 50 `#FCFAF9` 100 `#F5F1F0` 200 `#E8E2E0` 300 `#D2CAC7` 400 `#988E8A` 500 `#7C706B` 600 `#635853` 700 `#493E3A` 800 `#312824` 900 `#1D1512` 950 `#110C09` |
| `raqq` | 50 `#FAF4E8` 100 `#F4E9D6` 200 `#EBDBC2` 300 `#D8C2A4` 500 `#896C55` 600 `#6F5442` 700 `#584032` 900 `#291A12` |
| `zunjufr` | 100 `#FEE7E2` 200 `#FBCDC3` 300 `#F6A190` 400 `#EE6C55` 500 `#C83820` 600 `#AD2D17` 800 `#551D14` |
| `zinjar` | 100 `#DBF4E9` 300 `#6BCBA9` 500 `#1D755A` 600 `#16604A` 800 `#0E3629` |
| `zirnikh` | 100 `#FBEDCD` 300 `#F2C156` 500 `#B97F12` 600 `#865812` 800 `#432E0F` |
| `lazward` | 100 `#E2ECFA` 300 `#8EB6F1` 500 `#2C5BA8` 600 `#244990` 800 `#1C2F53` |
| `anbar` | 100 `#FBE7EB` 300 `#F49BB1` 500 `#97224D` 800 `#4B1B29` |

### Semantic tokens

| Token | Use | Light | Dark | Sepia |
|---|---|---|---|---|
| `page` | Ground of every screen | `#FCFAF9` | `#110C09` | `#F4E9D6` |
| `raised` | Sheets, player, selected segment | `#FFFFFF` | `#1F1815` | `#FAF4E8` |
| `sunken` | Fields, quiet areas, the counting zone | `#F5F1F0` | `#19120F` | `#EBDBC2` |
| `ink` | Main text, the thick line | `#1D1512` | `#EEE8E4` | `#291A12` |
| `ink2` | Supporting text | `#635853` | `#BCB4AF` | `#584032` |
| `ink3` | Hints, disabled text | `#736863` | `#9F9691` | `#6F5442` |
| `line` | Hairlines between rows | `#E8E2E0` | `#342C28` | `#D8C2A4` |
| `lineStrong` | Outlines of controls, the thin line | `#8E847F` | `#786E69` | `#896C55` |
| `solid` | The one main button | `#1D1512` | `#EEE8E4` | `#291A12` |
| `onSolid` | Text on it | `#FCFAF9` | `#110C09` | `#FAF4E8` |
| `wash` | Pressed, tonal buttons, tags | `#E8E2E0` | `#302824` | `#EBDBC2` |
| `onWash` | Text on it | `#1D1512` | `#EEE8E4` | `#291A12` |
| `met` | A zone when its count is complete or the qibla is met: ink by day, a raised brown at night so it does not glare | `#1D1512` | `#3D332F` | `#291A12` |
| `onMet` | Text on it | `#FCFAF9` | `#F3EFEC` | `#FAF4E8` |
| `now` | The red dot | `#C83820` | `#EE6C55` | `#B83217` |
| `nowText` | Red text (rare) | `#AD2D17` | `#F58A75` | `#97230B` |
| `nowSoft` | Wash behind something happening now | `#FEE7E2` | `#551D14` | `#F4CCBE` |
| `wird` | Flag of الورد | `#1D755A` | `#6BCBA9` | `#16604A` |
| `onWird` | Name on it | `#FFFFFF` | `#110C09` | `#FFFFFF` |
| `hifz` | Flag of الحفظ | `#B97F12` | `#F2C156` | `#A77112` |
| `onHifz` | Name on it | `#110C09` | `#110C09` | `#110C09` |
| `muraja` | Flag of المراجعة | `#2C5BA8` | `#8EB6F1` | `#244990` |
| `onMuraja` | Name on it | `#FFFFFF` | `#110C09` | `#FFFFFF` |
| `ok` | Working | `#16604A` | `#6BCBA9` | `#15563F` |
| `okSoft` | Its notice | `#DBF4E9` | `#0E3629` | `#C8DFC3` |
| `warn` | Needs attention | `#865812` | `#F2C156` | `#73480D` |
| `warnSoft` | Its notice | `#FBEDCD` | `#432E0F` | `#F1D49B` |
| `bad` | Error, destructive | `#97224D` | `#F49BB1` | `#871A3C` |
| `onBad` | Text on it | `#FFFFFF` | `#110C09` | `#FFFFFF` |
| `badSoft` | Its notice | `#FBE7EB` | `#4B1B29` | `#EFCCCF` |
| `focus` | Focus ring | `#2C5BA8` | `#8EB6F1` | `#244990` |
| `skeleton` | Loading blocks | `#E8E2E0` | `#2D2623` | `#D8C2A4` |
| `scrim` | Behind a sheet, at 52% | `#110C09` | `#060302` | `#1A0F08` |

### Themes

- **light (فاتح).** Noon, outdoors, glare. Near-white ground, 17:1 text.
- **dark (داكن).** Before dawn and in bed. Warm black, text held at 16:1 instead of pure white so it does not glow, the dot lightened to 6:1.
- **sepia (ورقي).** Long evening reading. Real paper tone, brown-black ink, less blue light. Follows into every screen, not only the mushaf.
- **Automatic (تلقائي), the default.** Follows the phone. Sepia is chosen by hand.

### Reading papers

A paper is exactly three values, because the page art is two colourless layers: page fill, text ink, ornament ink. The design adds two washes (recited, selected) and one tone for the running head. Default «تلقائي»: كريمي in the light theme, ليلي in the dark one, سيبيا in the sepia one. Choosing a paper by hand turns that off. The six stored choices keep their names, so nobody loses a setting. Inside the reader the controls take the colours of the paper, not of the app theme, so a dark app with a cream page keeps legible flags.

| Paper | Fill | Text | Ornament | Recited | Selected | Margin notes | Text contrast |
|---|---|---|---|---|---|---|---|
| كريمي `cream` | `#FBF7ED` | `#18110B` | `#9D4730` | `#FCD6CB` | `#DDD8D0` | `#615448` | 17.47:1 |
| أبيض `white` | `#FFFFFF` | `#110C09` | `#AC4530` | `#FFDBD3` | `#E3DFDC` | `#635853` | 19.44:1 |
| سيبيا `sepia` | `#F1E2CA` | `#1B0E07` | `#843B28` | `#F0BBA7` | `#D1C4B2` | `#5D4434` | 14.81:1 |
| أخضر `green` | `#E1F2E6` | `#0A1610` | `#215F48` | `#F3CBB5` | `#C4D7CE` | `#3A5046` | 15.9:1 |
| ليلي `night` | `#0E0B0A` | `#DCD6CF` | `#C27F6A` | `#4B231C` | `#322D29` | `#A8A29B` | 13.6:1 |
| ليلي أزرق `blue` | `#11192A` | `#D7DFE7` | `#85AAD1` | `#5A2A28` | `#303A50` | `#A5B1C0` | 13.04:1 |

### Measured contrast

213 pairs, none fails. Text needs 4.5:1, controls, flags and the dot 3:1, Quran text 7:1.

| Pair | Needs | Light | Dark | Sepia |
|---|---|---|---|---|
| ink on page | 4.5:1 | 17.27 | 16.01 | 13.97 |
| ink on raised | 4.5:1 | 17.98 | 14.42 | 15.33 |
| ink on sunken | 4.5:1 | 16.03 | 15.24 | 12.35 |
| ink2 on page | 4.5:1 | 6.61 | 9.52 | 7.96 |
| ink2 on raised | 4.5:1 | 6.88 | 8.57 | 8.74 |
| ink2 on sunken | 4.5:1 | 6.14 | 9.06 | 7.04 |
| ink3 on page | 4.5:1 | 5.19 | 6.71 | 5.78 |
| ink3 on raised | 4.5:1 | 5.40 | 6.04 | 6.34 |
| ink3 on sunken | 4.5:1 | 4.81 | 6.39 | 5.11 |
| ink on wash | 4.5:1 | 14.03 | 11.89 | 12.35 |
| ink2 on wash | 4.5:1 | 5.37 | 7.07 | 7.04 |
| onSolid on solid | 4.5:1 | 17.27 | 16.01 | 15.33 |
| onMet on met | 4.5:1 | 17.27 | 10.72 | 15.33 |
| nowText on page | 4.5:1 | 6.38 | 8.12 | 6.82 |
| nowText on raised | 4.5:1 | 6.64 | 7.31 | 7.49 |
| nowText on nowSoft | 4.5:1 | 5.61 | 5.58 | 5.56 |
| ink on nowSoft | 4.5:1 | 15.19 | 11.00 | 11.37 |
| now on page | 3:1 | 4.99 | 6.40 | 4.98 |
| now on raised | 3:1 | 5.19 | 5.76 | 5.47 |
| now on sunken | 3:1 | 4.63 | 6.09 | 4.40 |
| lineStrong on page | 3:1 | 3.51 | 3.92 | 4.03 |
| lineStrong on raised | 3:1 | 3.65 | 3.53 | 4.42 |
| lineStrong on sunken | 3:1 | 3.25 | 3.73 | 3.56 |
| wird on page | 3:1 | 5.39 | 9.94 | 6.23 |
| wird on raised | 3:1 | 5.61 | 8.95 | 6.83 |
| hifz on page | 3:1 | 3.30 | 11.61 | 3.48 |
| hifz on raised | 3:1 | 3.44 | 10.45 | 3.82 |
| muraja on page | 3:1 | 6.37 | 9.36 | 7.19 |
| muraja on raised | 3:1 | 6.63 | 8.43 | 7.89 |
| onWird on wird | 4.5:1 | 5.61 | 9.94 | 7.48 |
| onHifz on hifz | 4.5:1 | 5.65 | 11.61 | 4.64 |
| onMuraja on muraja | 4.5:1 | 6.63 | 9.36 | 8.64 |
| ok on page | 4.5:1 | 7.19 | 9.94 | 7.18 |
| ok on raised | 4.5:1 | 7.48 | 8.95 | 7.87 |
| ok on okSoft | 4.5:1 | 6.46 | 6.80 | 6.08 |
| warn on page | 4.5:1 | 5.90 | 11.61 | 6.56 |
| warn on raised | 4.5:1 | 6.14 | 10.45 | 7.20 |
| warn on warnSoft | 4.5:1 | 5.29 | 7.66 | 5.50 |
| bad on page | 4.5:1 | 7.61 | 9.41 | 7.79 |
| bad on raised | 4.5:1 | 7.92 | 8.48 | 8.55 |
| bad on badSoft | 4.5:1 | 6.69 | 6.83 | 6.33 |
| ink on okSoft | 4.5:1 | 15.52 | 10.96 | 11.83 |
| ink on warnSoft | 4.5:1 | 15.49 | 10.57 | 11.70 |
| ink on badSoft | 4.5:1 | 15.18 | 11.63 | 11.36 |
| onBad on bad | 4.5:1 | 7.92 | 9.41 | 9.36 |
| focus on page | 3:1 | 6.37 | 9.36 | 7.19 |
| focus on raised | 3:1 | 6.63 | 8.43 | 7.89 |

## 6. Typography

| Face | Role | File | Why |
|---|---|---|---|
| Kufam | Names | Variable 400 to 900, OFL, 419 KB | Heavy flat Kufic that takes a kashida cleanly. It sets names: prayers, surahs, books, titles. Off below 19. |
| Fustat | Interface and numerals | Variable 200 to 800, OFL, 169 KB | A Kufic skeleton drawn for small sizes, open counters, beautiful Arabic-Indic digits and a matching Latin, so English and digits need no second face. |
| Scheherazade New | Vowelled text | Medium and SemiBold, OFL, 569 + 576 KB | A naskh whose vowel marks stay clear and apart at 20 to 38. Hadith, adhkar and typeset ayat only. |
| The page art | Quran | Bundled images | A single ayah or page is always the printed Madinah page art, never typeset. Typeset ayat appear only in lists of results. |

| Role | Face and weight | Size / line | Largest scale | Flutter |
|---|---|---|---|---|
| name (الاسم) | Kufam 800 | 72 / 97 | 125% | `displayLarge` |
| count (العدّ) | Fustat 300 | 120 / 120 | 115% | `ReadingText.count` |
| display (العرض) | Kufam 800 | 38 / 55 | 140% | `displaySmall` |
| title (العنوان) | Kufam 700 | 24 / 36 | 160% | `headlineSmall` |
| screen title (عنوان الشاشة) | Kufam 700 | 20 / 29 | 150% | `titleLarge` |
| heading (العنوان الفرعي) | Kufam 700 | 19 / 29 | 200% | `titleMedium` |
| row (الصف) | Fustat 600 | 17 / 26 | 200% | `bodyLarge` |
| body (المتن) | Fustat 400 | 16 / 26 | 200% | `bodyMedium` |
| label (الزر) | Fustat 700 | 16 / 22 | 200% | `labelLarge` |
| caption (التعليق) | Fustat 500 | 14 / 22 | 200% | `bodySmall` |
| tab (القسم) | Fustat 500 | 13 / 18 | 130% | `labelSmall` |
| number (الرقم) | Fustat 600 | 30 / 42 | 150% | `headlineMedium` |
| dhikr (الذكر) | Scheherazade New 600 | 38 / 67 | 150% | `ReadingText.dhikr` |
| hadith (الحديث) | Scheherazade New 500 | 23 / 45 | 200% | `ReadingText.hadith` |
| snippet (المقتطف) | Scheherazade New 500 | 20 / 36 | 200% | `ReadingText.snippet` |

- **Ligatures.** Fustat runs with `liga` off and Kufam below 40 with `liga` and `calt` off. Their default stacked forms turn «الريح» and «يحتاج» into riddles at 14 to 17. The big name keeps them. Scheherazade New keeps everything on.
- **Kashida.** Only in the one big name, in one hand-chosen place per word (الفجـــر، الظهـــر، العصـــر، المغـــرب، العشـــاء، الجمـــعة). If the word does not fit the width, the kashida goes first, then the size. Never in الله, in Quran text or in running text.
- **Numerals.** Arabic-Indic digits in Arabic, Latin in English. Tabular figures only while a countdown runs; clock times stay proportional so the colon does not open a hole.
- **Word space.** Fustat’s word space is tightened by 5%; its default leaves gaps in Arabic.
- **Large text.** Everything scales with the system up to 200%. Large sizes have their own ceiling (last column). Above 130% the six labels under the day line become full rows, segmented controls become radio rows, two buttons stack, and rows let their value drop under the title. Nothing is cut with an ellipsis that carries meaning.
- **Reading size.** Hadith and adhkar add the reader’s own five steps (0.85, 1, 1.2, 1.4, 1.6) on top of the system size. The mushaf page is art and does not scale; landscape scroll is its large size.

## 7. Space, shape and depth

Spacing: `s1` 4, `s2` 8, `s3` 12, `s4` 16, `s5` 20, `s6` 26, `s7` 34, `s8` 48. Radius: `none` 0 (planes, the line, the navigation bar, the dock: things that meet); `r1` 4 (tags, skeletons, highlight corners); `r3` 14 (buttons, fields, notices, cards); `r4` 24 (top of a sheet, dialogs); `full` 999 (icon buttons, chips, play).

- **Straight or round.** Things that meet are straight, things that are pressed are round. This is the only shape rule and it explains every radius.
- **Borders.** 1 hairline between rows, 1.5 around controls, 2 in ink where two planes meet (page and dock, text and counting zone).
- **Elevation.** None on the page. Planes differ by tone. Only a sheet or dialog lifts: a 52% scrim and one soft shadow (0, -10, blur 34, 16%). In the dark theme the raised tone does the work.
- **Grid.** 4 columns under 600 with a 20 margin and 8 between controls. From 600: a navigation rail, 32 margins, content no wider than 640, and المصحف shows the index beside the page.
- **Safe areas.** Everything is edge to edge. The top bar starts under the status bar; the navigation, dock, counting zone and sheets extend their colour under the home indicator and add its height to their padding.
- **Touch.** 48 by 48 at least, 8 apart. The visible shape may be smaller, the target may not. The main action of a screen sits in the lower half.
- **Landscape.** The reader scrolls the page at full width with the head line only; the dock hides until a tap. The counting session puts the text and the zone side by side.

## 8. Icons

HugeIcons, stroke rounded, 24 grid, 1.5 stroke, round caps and joins (the free set, MIT). It is already a dependency of the app and it is the only broad set with a mushaf stand, tasbih, Kaaba and du’a drawn in the same hand. One custom glyph is added: «اليوم», the ف of the logo.

- One stroke weight: 1.5. The current tab draws at 2.
- Fill means "on" (محفوظة) or "play and pause". Nothing else is filled.
- Icons take the text colour. No coloured icons except inside a notice.
- 24 in rows and bars, 20 beside a label, 28 in the player and empty states.
- An icon stands alone only for back, search, settings, close, play, previous, next, more and qibla. Everything else carries its word.
- Never an emoji, a crescent, or a mosque used as decoration.

Right to left:

- Mirrors with direction: back, the row chevron, undo, previous and next, list and text-align glyphs.
- Never mirrors: play and pause, search, clock, check, download, the numbers on repeat-one, the Kaaba, the logo.
- In the reader, previous and next follow the mushaf (next is to the left) in both languages.

| Group | Icons (kit name → HugeIcons) |
|---|---|
| Navigation | today → custom, mushaf → Quran01, adhkar → Tasbih, hadith → Books01, search → Search01, settings → Settings01, back → ArrowRight01, fwd → ArrowLeft01, up → ArrowUp01, down → ArrowDown01, close → Cancel01, more → MoreVertical, menu → Menu01 |
| Reading | fasil → Bookmark02, places → AllBookmark, save → Favourite, tafsir → Note01, share → Share03, copy → Copy01, textsize → TextFont, view → View, list → ListView, edit → Edit02, delete → Delete02, undo → Undo03, theme → PaintBoard |
| Listening | play → Play, pause → Pause, prev → Previous, next → Next, repeat → Repeat, repeatone → RepeatOne01, timer → Timer02, speed → DashboardSpeed01, reciter → Mic01, listen → Headphones, download → Download01, done → CheckmarkCircle02 |
| Prayer and place | qibla → Kaaba01, location → Location01, compass → Compass, bell → Notification02, belloff → NotificationOff02, adhan → VolumeHigh, tone → Notification01, vibrate → SmartPhone01, mute → VolumeOff, calendar → Calendar03, clock → Clock01, globe → Globe02 |
| Adhkar occasions | wake → AlarmClock, sun → Sun03, night → Bed, travel → Airplane01, home → Home02, mosque → Mosque01, prayer → PrayerRug01, distress → Heartbreak, ill → Hospital01, rain → CloudAngledRain, dua → Dua, read → BookOpen01 |
| States and system | warn → Alert02, error → AlertCircle, info → InformationCircle, offline → WifiOff01, refresh → Refresh, battery → BatteryLow, lock → SquareLock02, privacy → SecurityCheck, help → HelpCircle, storage → Layers01, phone → SmartPhone01, language → LanguageCircle, image → Image01, video → Video01, touch → Touch01, plus → Add01, minus → Remove01, check → Tick02 |

## 9. Motion

| Token | Time | Curve | Use |
|---|---|---|---|
| press | 120 ms | standard | A button sinks to 0.97, a row takes its wash |
| change | 200 ms | standard | Tab, segment, switch, the thick part of the line moving |
| open | 320 ms | enter | A sheet or panel arrives |
| close | 220 ms | exit | It leaves |
| page | 280 ms | enter | Page turn when a button or the recitation turns it |
| settle | 700 ms | none | The counting zone rests after the last count (a rule from the data, not a flourish) |

| Curve | Value | Flutter |
|---|---|---|
| standard | cubic-bezier(.2, 0, 0, 1) | Easing.emphasized or Cubic(.2, 0, 0, 1) |
| enter | cubic-bezier(.05, .7, .1, 1) | Easing.emphasizedDecelerate |
| exit | cubic-bezier(.3, 0, .8, .15) | Easing.emphasizedAccelerate |

- **Page turn.** A swipe carries the page with the finger; the paper slides, it does not curl. Next is to the left in both languages, because the mushaf reads that way.
- **Sheets.** Come from the bottom edge, follow the finger down, and leave faster than they came.
- **Panels in the reader.** The page slides by whole lines in the same 320 ms, so the ayah and its panel move as one.
- **The dot.** The only thing that moves by itself: once a minute along the day line, and to the next ayah during a recitation.
- **Splash.** Under one second: the line runs from the right edge to the left, the dot lands. The same line becomes the day line of اليوم. No timer, no slogan; if the app is ready sooner it opens sooner.
- **Haptics.** A light tick per count, a longer one when a count completes, one when the qibla is met. One switch turns them off.
- **Reduced motion.** Slides and scales become a 120 ms cross-fade, page turns and jumps are instant, skeletons hold still, the splash shows its last frame. Nothing is conveyed by motion alone.

## 10. Components

### Button (الزر)

- **Anatomy.** Label (Fustat 700, 16), optional leading icon 20, ink fill, radius 14, 22 side padding.
- **Variants.** Primary (solid ink), tonal, outline, text, destructive.
- **Sizes.** 52 high; small 48. Never below 48.
- **States.** Pressed scales to 0.97 and dims; focused gets a 3px blue ring; loading keeps its width and shows a moving line, never a spinner; disabled drops to wash with readable text.
- **Right to left.** Leading icon sits at the right. Directional icons mirror, play does not.
- **Accessibility.** Role button. Loading announces «جارٍ التحميل». The label says what happens: «متابعة القراءة», not «موافق».
- **Do.** One solid button per screen: the thing most people came to do.
- **Don't.** Two solid buttons side by side, or a red button for anything that is not destructive.

### Icon button (زر الأيقونة)

- **Anatomy.** Icon 24 in a 48 round target.
- **Variants.** Plain, tonal, play (solid 52, 76 in the full player).
- **Sizes.** 48; play 52 / 76.
- **States.** Selected fills the icon, it does not change colour. Disabled 45% opacity plus an announced state.
- **Right to left.** رجوع points right, the row chevron points left; previous and next mirror so "next" is where the text goes.
- **Accessibility.** Always carries a spoken name and a long-press tooltip. A toggle announces on or off.
- **Do.** Use only for actions every reader knows: back, search, close, play.
- **Don't.** An unlabelled icon for something only this app does. Write the word.

### Filter chip (الشريحة)

- **Anatomy.** Label 15/600, 1.5px outline, full radius.
- **Variants.** Choice, count, removable.
- **Sizes.** 40 drawn, 48 touch.
- **States.** Selected turns solid ink. Colour is never the only sign: weight and fill both change.
- **Right to left.** The row starts at the right and scrolls left.
- **Accessibility.** Announced as selected or not. A group has a name («الدرجة»).
- **Do.** Filters that apply at once and can be seen while reading the list.
- **Don't.** Navigation. Use tabs or rows.

### Segmented control (مفتاح الاختيار)

- **Anatomy.** Sunken track, raised selected segment with an ink outline.
- **Variants.** 2 to 4 equal choices.
- **Sizes.** 52 track, 44 segments with a 52 touch area.
- **States.** The outline slides in 200 ms; with reduced motion it jumps.
- **Right to left.** First choice at the right.
- **Accessibility.** Radio group: each segment says its position («٢ من ٣»). At large text it becomes a list of radio rows.
- **Do.** Choices between equals: صفحة / تمرير.
- **Don't.** On and off. That is a switch.

### Switch, slider, stepper (المفاتيح والمقادير)

- **Anatomy.** The slider is the line: thick up to the value, thin after it.
- **Variants.** Switch, slider, stepper, radio.
- **Sizes.** Switch 52x32 in a 64 row; slider thumb 24 in a 48 band; stepper buttons 48.
- **States.** On is solid ink with a large knob, so the state shows without colour.
- **Right to left.** The slider fills from the right. The switch is on when its knob is at the left.
- **Accessibility.** The whole row toggles. A slider speaks its value in words («قبل ١٥ دقيقة»), and has a stepper or shortcuts beside it.
- **Do.** A switch for something that takes effect at once.
- **Don't.** A slider as the only way to set an exact number.

### List row (الصف)

- **Anatomy.** Lead (icon 24 or number), title 17/600, one supporting line 14, trailing value or one action, hairline between rows.
- **Variants.** Navigation, action at the end, value, switch, selected.
- **Sizes.** 64 minimum, grows with text; 20 side margins.
- **States.** Default, pressed (wash), focused (ring inside the row), selected (sunken plus the word «الحالية»), disabled, loading (skeleton of the same height).
- **Right to left.** Lead at the right, chevron at the left pointing left.
- **Accessibility.** The row is one button; a second action inside it is a separate, named button. Title and supporting line are read together.
- **Do.** Rows on a hairline for anything that repeats.
- **Don't.** Three actions on one row. Move them to the item.

### Card (البطاقة)

- **Anatomy.** Raised ground, hairline, radius 14, 16 padding.
- **Variants.** One only.
- **Sizes.** Full content width.
- **States.** Pressed uses wash. No shadow.
- **Right to left.** Mirrors.
- **Accessibility.** One heading, one main action.
- **Do.** A piece of text lifted out of its place: a saved ayah, the share preview.
- **Don't.** Grouping rows, tiles, or a card inside a card. A hairline does that.

### Tabs (الألسنة)

- **Anatomy.** Labels on a 2px line; the thick part of the line sits under the current one.
- **Variants.** Fixed, or scrolling when the labels do not fit.
- **Sizes.** 48 high.
- **States.** The thick part moves in 200 ms.
- **Right to left.** Starts at the right; swiping right goes to the next tab.
- **Accessibility.** Tab role with position. The panel takes the tab name.
- **Do.** Views of the same thing.
- **Don't.** More than four, or steps in a process.

### Bottom navigation (شريط الأقسام)

- **Anatomy.** Four destinations: icon 24, label 13, the thick piece of line above the current one.
- **Variants.** Bar on phones; the same four on a rail from 600 wide.
- **Sizes.** 60 plus the safe area.
- **States.** Current: ink, bolder icon, bolder label, and the bar.
- **Right to left.** اليوم first, at the right.
- **Accessibility.** Labels always shown, scaled up to 1.3; the current one is announced as selected.
- **Do.** Keep the four fixed.
- **Don't.** Badges or dots on the tabs. Nothing here asks for attention.

### Search field (حقل البحث)

- **Anatomy.** Icon, text, clear button once there is text. The caret is the red "now" mark.
- **Variants.** Global, and inside a book.
- **Sizes.** 52 high.
- **States.** Empty, focused (2px ink outline), filled, disabled.
- **Right to left.** Text starts at the right. Latin and digits keep their own direction.
- **Accessibility.** Labelled «بحث»; the result count is announced once typing pauses, not on each letter.
- **Do.** Say what can be searched in the hint.
- **Don't.** A search field that silently ignores some of what it promises.

### Sheet (الورقة السفلية)

- **Anatomy.** Handle, title and close, content, optional fixed action, over a scrim.
- **Variants.** Choice (closes on choosing), settings (stays, applies at once), share.
- **Sizes.** Fits its content up to the screen minus 60; radius 24 at the top.
- **States.** Opens in 320 ms from the bottom; drag down, scrim, back and close all dismiss.
- **Right to left.** Close at the left.
- **Accessibility.** Focus moves to the title and returns to the opener. Its own snackbars show above it. It is modal: the page behind it is hidden from the screen reader until it closes.
- **Do.** A short choice that belongs to what is behind it.
- **Don't.** A sheet over a sheet over a sheet. Push a page instead.

### Dialog (مربع الحوار)

- **Anatomy.** A question as the title, the consequence as one sentence, two verbs.
- **Variants.** Confirm, and one text field (تسمية الفاصل).
- **Sizes.** 26 side margins, radius 24.
- **States.** Fades and scales from 0.96 in 200 ms.
- **Right to left.** The safe choice at the right, first in reading order.
- **Accessibility.** Focus starts on the safe choice. Back means the safe choice.
- **Do.** Only for losing something that cannot be undone.
- **Don't.** Confirming what «تراجع» already covers.

### Snackbar (الإشعار العابر)

- **Anatomy.** What happened, and one action.
- **Variants.** With undo, with retry.
- **Sizes.** 52 minimum, above the navigation and the player.
- **States.** 8 seconds; stays until dismissed when a screen reader is on.
- **Right to left.** Action at the left.
- **Accessibility.** Polite live region.
- **Do.** Name the thing that changed.
- **Don't.** «تم بنجاح».

### Notice (التنبيه في المكان)

- **Anatomy.** Icon, a bold sentence that says the problem, one sentence that says the way out.
- **Variants.** Neutral, warning, error, working.
- **Sizes.** Content width.
- **States.** Stays until the cause is gone.
- **Right to left.** Icon at the right.
- **Accessibility.** Error and warning are announced once. The icon is never the only sign.
- **Do.** Say which setting and what it breaks.
- **Don't.** Red for something that is only out of date.

### The line (السطر)

- **Anatomy.** A baseline: 9 thick where it is past, 3 thin where it is ahead, teeth for real marks, one red dot 24 above it at "now".
- **Variants.** Day, range, set, mushaf (30 juz teeth plus your flags), tab indicator, slider.
- **Sizes.** 36 high for the day, 22 for a range, 6 for a set. The whole band is a 48 target when it can be dragged.
- **States.** No data: a thin line with no dot. Loading: thin line, labels as skeletons. The dot moves once a minute, never per second.
- **Right to left.** Past is on the right. It always runs with the reading direction, also in the English UI for the mushaf line; the day line mirrors with the language.
- **Accessibility.** One element with a sentence: «الآن الجمعة، العصر بعد ساعتين و٢٣ دقيقة». Teeth are not read one by one.
- **Do.** Put a mark on it only for something real.
- **Don't.** Decoration, or a progress bar for loading.

### Prayer countdown (الصلاة الآن)

- **Anatomy.** The current prayer as the big name, the next one in one phrase, the day line.
- **Variants.** Normal, last ten minutes, Fajr window, after Isha, no location, out of date.
- **Sizes.** Name slot fixed at 90 so the page never jumps between prayers.
- **States.** Minutes in words; seconds only in the last ten minutes. At the time itself the name changes and the line «حان وقت العصر» stays for one minute.
- **Right to left.** One phrase, read from the right; no pieces at opposite edges.
- **Accessibility.** One button to المواقيت with the whole sentence as its label. Not a live region: it speaks when focused.
- **Do.** Kashida in one place in the name, chosen by hand for each prayer.
- **Don't.** A second-by-second clock all day. It hurries people.

### Audio player, mini (المشغّل المصغّر)

- **Anatomy.** Range line on its top edge, ayah and reciter, previous, play or pause, next.
- **Variants.** Docked above the navigation; inside the reader it is the dock.
- **Sizes.** 64 high.
- **States.** Playing, paused, waiting, failed. Failure keeps the bar and says why.
- **Right to left.** Text at the right; next points left.
- **Accessibility.** Three named buttons and one «فتح المشغّل» button. State changes are announced, ayah changes are not.
- **Do.** Keep it wherever audio is alive.
- **Don't.** Hiding pause because something else is open.

### Audio player, full (المشغّل)

- **Anatomy.** Surah name, the ayah in real mushaf lines, range line, transport in the thumb zone, then four rows showing their values.
- **Variants.** Listening; memorising (passage, repeats as dots, a pause to repeat aloud).
- **Sizes.** Play 76, neighbours 48.
- **States.** As the mini player, plus settings open. Settings can be set before playing.
- **Right to left.** Next is at the left, where the text goes.
- **Accessibility.** Order: name, ayah, position, transport, settings.
- **Do.** Show the current value on each setting row.
- **Don't.** Icons alone for repeat and timer.

### Ayah action bar (خيارات الآية)

- **Anatomy.** The ayah it acts on, two lines of its tafsir, one solid action, four labelled ones.
- **Variants.** With the tafsir preview (المعنى) or without it (الخيارات); surah start (listen from the start, listen to the page).
- **Sizes.** 48 targets; labels 13, growing to 1.35.
- **States.** Saved fills the heart and the word becomes «محفوظة». Undo takes the place of the preview.
- **Right to left.** Listen at the right, under a right thumb.
- **Accessibility.** Announced as a group named after the ayah. Closing returns focus to the page.
- **Do.** Take its own space; slide the page by whole lines so the ayah stays.
- **Don't.** A floating bubble over the text.

### Bookmark ribbon (الفاصل)

- **Anatomy.** A flag with a notch; green, ochre or blue, with its name.
- **Variants.** Named flag, margin flag, row.
- **Sizes.** Named 26 high; margin 28x22, touch 48x48.
- **States.** Placed, not placed, on this page (the foot names it), moved (snackbar with undo).
- **Right to left.** Points into the page from the paper’s outer edge, which is the left on every page here.
- **Accessibility.** Spoken as «فاصل الورد، الكهف ١٠». Colour is never the only difference: the name or the foot line says which.
- **Do.** Let people rename them; the colour stays.
- **Don't.** A fourth flag, or a flag that moves by itself.

### Tafsir panel (لوحة التفسير)

- **Anatomy.** Which ayah, previous and next, close; the text; the source.
- **Variants.** Preview of two lines, full.
- **Sizes.** Up to half the screen; full height on short screens.
- **States.** Loading, loaded, failed with the real cause, long text scrolls inside.
- **Right to left.** Always right to left, also in English.
- **Accessibility.** Text scales fully. Stepping announces the ayah.
- **Do.** Keep the ayah visible above it.
- **Don't.** Cutting the text without saying so.

### Hadith (الحديث)

- **Anatomy.** Number in the margin, vowelled text, source line; the grade as a small outlined word.
- **Variants.** In continuous reading, on its own page, of the day.
- **Sizes.** Text 23 on 45 line height, five reading sizes.
- **States.** Tapped (its actions open in their own space), saved (heart under the number), not loaded (skeleton), page failed (notice where the text stops).
- **Right to left.** Translation is left to right in its own block.
- **Accessibility.** Heading «حديث ١» then text. Vowel marks are kept; the reader’s speech setting decides.
- **Do.** Keep chain and wording as one text, as the source gives it.
- **Don't.** Colouring grades green and red.

### Dhikr counter (العدّاد)

- **Anatomy.** The words above, a full-width zone below with the number, the dots and one instruction.
- **Variants.** Counted, one time («مرة واحدة»), complete.
- **Sizes.** Zone at least 45% of the screen; number 120. 33 is 11 by 3, 34 is 17 by 2, 100 is 20 by 5, 3 and 7 are one row of large dots.
- **States.** Ready, counting, complete (the zone turns to ink and ignores touches while it settles), undo.
- **Right to left.** Dots fill from the right.
- **Accessibility.** One button: name of the dhikr, value «١٢ من ٣٣». Speaks only the last count, not each one. A light tick per count, a longer one at the end; can be turned off.
- **Do.** Count anywhere in the zone, with either thumb.
- **Don't.** Counting when the text is touched, or moving on under a tapping thumb.

### Skeleton (هيكل التحميل)

- **Anatomy.** Blocks in the shape and height of what is coming.
- **Variants.** Row, text, page (fifteen lines), day line.
- **Sizes.** Exactly the final heights, so nothing jumps.
- **States.** Still for the first 300 ms, then a slow fade between two tones; still with reduced motion.
- **Right to left.** Short lines end at the left.
- **Accessibility.** One «جارٍ التحميل» for the region; the blocks are hidden from the reader.
- **Do.** Only for what is really loading. Known parts show at once.
- **Don't.** A skeleton for data that lives on the phone, or a spinner.

### Empty, error, offline (الفراغ والخطأ وعدم الاتصال)

- **Anatomy.** Icon, what is true, what to do, one button.
- **Variants.** Empty (first use), error, offline, no results, not allowed.
- **Sizes.** Centred in the free space; one line of icon, never an illustration.
- **States.** Offline says what still works. An error that touches saved things says first that nothing is lost.
- **Right to left.** Centred.
- **Accessibility.** Heading first; the button is reachable straight after.
- **Do.** Name the cause that is known.
- **Don't.** Blaming the internet for every failure, or showing "empty" when loading failed.

## 11. Information architecture

Four tabs, one for each reason people open the app in a day: the time, the Quran, the remembrance, the hadith. Prayer times are not a tab because the first tab already answers them at launch, and their detail is one tap below. Search is not a tab because it belongs to all four, so it sits in the same corner of each. Settings is monthly, so it lives on اليوم only.

- **اليوم**
  - المواقيت
    - تنبيه الصلاة (sheet)
    - الشهر
    - الموقع (sheet)
  - القبلة
  - الإعدادات
    - المظهر
    - الأذان والتذكيرات
    - شريط المواقيت
    - حالة التنبيهات
    - التنزيلات والمساحة
    - عن التطبيق
- **المصحف**
  - السور
  - الأجزاء
  - أماكني
  - القراءة (full screen)
    - الفهرس (sheet)
    - العرض (sheet)
    - فاصل (sheet)
    - التفسير (panel)
    - المشغّل (sheet)
    - مشاركة الآية (sheet)
- **الأذكار**
  - جلسة العدّ (full screen)
    - القائمة (sheet)
    - خيارات القراءة (sheet)
    - المصدر (sheet)
  - أدعية لكل حال
    - قراءة الدعاء (full screen)
  - الأذكار المحفوظة
- **الحديث**
  - محتويات الكتاب
    - قراءة الكتاب (full screen)
    - التصفية (sheet)
  - الحديث (full screen)
  - الأحاديث المحفوظة

On every tab: البحث, from the top bar of every tab; المشغّل المصغّر, above the navigation while a recitation exists.

### Main path of each reader

| Reader | Path | Taps from launch | What happens |
|---|---|---|---|
| Daily reader (القارئ اليومي) | اليوم → القراءة | 1 tap | Opens the app, sees the lines where reading stopped, one tap on متابعة القراءة, reads. The place saves itself. الورد moves only when asked. |
| Listener (المستمع) | اليوم → المشغّل | 1 tap | One tap on play beside متابعة القراءة, or play on any surah in المصحف. The mini player follows to every tab; the sleep timer and repeat are set once in المشغّل, before or during. |
| Prayer-times user (متابع المواقيت) | اليوم | 0 taps | Opens the app and has the answer: the prayer now, the next one, how long. One tap on it for the whole day, the alerts and the month. |
| Adhkar reader (الذاكر) | اليوم → الجلسة | 1 tap | The set that is due now is on اليوم. One tap starts it where it was left, and the thumb counts without looking. |
| Hadith reader (قارئ الحديث) | الحديث → القراءة | 2 taps | الحديث opens on the book and the hadith where reading stopped. Reading runs on through the kitab like a page. |

### Rules of movement

- **System back.** Closes the panel, then the sheet, then the route, then goes to اليوم, then leaves the app.
- **Reading pages.** A page where a text is being read (the mushaf, a counting session, a kitab, one hadith, one du’a) is full screen: its own dock takes the place of the tabs. Search and first run are full screen too. Every other page keeps the tabs.
- **Re-tapping a tab.** Scrolls to the top; a second time returns to the root of the tab.
- **Notification taps.** Adhan and reminder open المواقيت. A late alert opens حالة التنبيهات. The strip opens اليوم. The recitation opens the reader on its ayah.
- **Leaving the reader.** Recitation goes on; the mini player takes over.
- **Tablets and landscape.** From 600 wide the four tabs become a rail. المصحف shows the index beside the page. The counting session splits side by side.
- **Jumps.** A jump never moves متابعة القراءة. The way back stays on screen until the next page is turned by hand.

## 12. Rules every screen follows

1. One big name per screen, a real name: a prayer, a surah, a set, a book, a step.
2. The line is one continuous thing with named teeth. The dot sits on the end of its thick part.
3. Red is only "now", at most once on a screen.
4. One solid button on the active layer. Undo is underlined text. Sheets that apply at once have no confirm button.
5. No sheet over a sheet. The lower part swaps, or a page is pushed.
6. Quran text never moves or shrinks when controls open, and is never covered. The tafsir panel slides the page by whole lines.
7. One ayah or a page is always the printed art. Sacred text is never cut inside the name of Allah or a salutation, sliced at a fold, or stretched.
8. Every target is 48 by 48 or more. Single choices are radios, and the whole row is the target.
9. A state says the real cause, what still works, and that nothing was lost.
10. Which prayer is "now" has one rule everywhere: from its time to the next. Fajr ends at sunrise. From sunrise to Dhuhr none is current and the next one leads. From midnight to Fajr the name stays العشاء while the date moves on.
11. Copy: gender-neutral nouns, no second person, no praise. Correct plurals (٣ آيات، ١١ آية، ١١٠ آيات). One name per thing: متابعة القراءة، الموقع، فاصل، محفوظة، المقطع.

## 13. Screens

### البداية (First run)

Three questions, one word each. The word stands on the same line the day will stand on, so setup teaches how to read اليوم. Every question can be skipped and nothing closes the app.

#### شاشة البداية (Splash)

route. Phones: `launch-splash`.

- **Purpose.** Show the mark while storage opens, then leave.
- **Main action.** None. It ends by itself in under one second.
- **Entry.** Every cold start, right after the OS launch screen.
- **Layout.** The mark stands at the centre and its base stroke runs from edge to edge. No text and no progress, because nothing is waited for on purpose.
- **Gestures.** None. Back leaves the app.
- **One hand.** Nothing to reach.
- **Accessibility.** Read once as «الفرقان». No live region and no focus stop.
- **New data or logic.** Remove the 7 second sequence, the slogan and the splash setting. Start-up work must run beside the line, never after it.

| State | What happens | Copy |
|---|---|---|
| First frame | Identical to the OS launch screen, so there is no jump. |  |
| Last frame | The line has drawn from right to left and the dot has landed. This is the drawn phone. |  |
| Reduced motion | The last frame shows at once. |  |
| First run | Replaced by step 1, whose line continues from this one. Otherwise replaced by اليوم. |  |
| Opened from a notification | The splash still ends under one second and the destination of the notification opens, not اليوم. |  |
| Storage cannot open | Replaced by the start-up failure screen. |  |

| Arabic | English |
|---|---|
| الفرقان | Al-Furqan |

#### اللغة (Step 1: language)

route. Phones: `launch-language`.

- **Purpose.** Confirm the language and say in one line what the app holds.
- **Main action.** متابعة (solid, bottom).
- **Entry.** First run only, after the splash. Existing users never see it.
- **Layout.** Logo in ink, then the step name with Language beside it, then the line with three marks. The two choices sit just above the button, close to the thumb.
- **Gestures.** Tapping a language applies it to the whole screen at once. Swipe between steps is off, because a swipe is not an answer. Back leaves the app.
- **One hand.** Both choices and both buttons are in the lower half.
- **Accessibility.** Radio group named اللغة. The step line is read as «الخطوة ١ من ٣، اللغة العربية». The word English carries its own language tag.
- **New data or logic.** Read the device language on first run. Store the step index. Skipping must store alerts as off, which is a change from today.

| State | What happens | Copy |
|---|---|---|
| Device in Arabic | العربية is chosen and marked as the device language. | لغة الهاتف |
| Device in English | The screen opens in English and left to right: Language is the big name, اللغة stands beside it, and English is chosen. | Device language |
| Device in another language | العربية is chosen, with no device note on either row. |  |
| Setup skipped | Opens اليوم with no location and no alerts. اليوم shows one row that offers the location. | الدخول بلا إعداد |
| App closed before the end | Setup resumes at the last step reached, with the answers kept. |  |

| Arabic | English |
|---|---|
| اللغة | Language |
| القرآن والمواقيت والأذكار والحديث في تطبيق واحد. | Quran, prayer times, adhkar and hadith in one app. |
| لغة الهاتف | Device language |
| اللغة والموقع والأذان تتغيّر لاحقًا من الإعدادات. | Language, location and adhan can be changed later in Settings. |
| متابعة | Continue |
| الدخول بلا إعداد | Enter without setup |

#### الموقع (Step 2: location)

route. Phones: `launch-location`, `launch-finding`, `launch-denied`.

- **Purpose.** Get a location for the times and the qibla, by device or by city.
- **Main action.** تحديد الموقع (solid). After a refusal, اختيار مدينة takes its place.
- **Entry.** متابعة on step 1.
- **Layout.** The step name and the line stay where they were in step 1. What is sent and what is not sits above the two ways, so it is read before the tap.
- **Gestures.** تحديد الموقع is the only thing here that opens the OS location prompt. Back returns to step 1.
- **One hand.** Both ways share the bottom row, with ليس الآن under them.
- **Accessibility.** The search is a polite live region and its two rows are marked busy. The notice is read when it appears. Focus moves to the step name on each change.
- **New data or logic.** Show the result of the prompt, which is silent today. Resume the check on return from phone settings. Manual city needs the city list.

| State | What happens | Copy |
|---|---|---|
| At rest | Two ways side by side and a skip. | لحساب المواقيت واتجاه القبلة. |
| OS prompt | Drawn by the phone after تحديد الموقع. Its wording is the one in the app manifest. |  |
| Already allowed | تحديد الموقع searches at once, with no prompt. |  |
| Searching | Up to 15 seconds. متابعة moves on while the search goes on, and a city can be chosen instead. | جارٍ تحديد الموقع، وقد يستغرق ذلك حتى ١٥ ثانية. |
| Found | The city name is written under the mark, is announced, and step 3 opens. | القاهرة |
| Found without a city name | The mark says that the location is set. The name is looked up again later. | محدَّد |
| Found, no connection for the times | Setup goes on. اليوم says that the times need a connection once. | الموقع محدَّد. تظهر المواقيت عند توفّر الاتصال. |
| Not allowed | A city is the solid way. The mushaf, adhkar and hadith are named as working. | لم يُسمح بالوصول إلى الموقع |
| Refused once, can ask again | The second button is تحديد الموقع, not إعدادات الهاتف. | تحديد الموقع |
| Device location is off | Same layout as not allowed. The second button opens the location page of the phone settings. | خدمة الموقع متوقفة في الهاتف |
| No fix after 15 seconds | اختيار مدينة is solid and إعادة المحاولة is the outline button. | تعذّر تحديد الموقع خلال ١٥ ثانية |
| Back from phone settings | The permission is read again. If it is on, the search starts by itself. |  |
| ليس الآن | Stops any search and opens step 3 with no location. | ليس الآن |

| Arabic | English |
|---|---|
| الموقع | Location |
| لحساب المواقيت واتجاه القبلة. | For prayer times and the qibla direction. |
| ما يُرسل | What is sent |
| الموقع مقرّبًا إلى نحو كيلومتر واحد، إلى خدمة المواقيت وخدمة أسماء المدن. | The location rounded to about one kilometre, to the prayer times service and the city names service. |
| ما لا يُرسل | What is not sent |
| الموقع الدقيق. يبقى على الهاتف لاتجاه القبلة. | The exact location. It stays on the device for the qibla direction. |
| تحديد الموقع | Find location |
| اختيار مدينة | Choose a city |
| ليس الآن | Not now |
| جارٍ تحديد الموقع، وقد يستغرق ذلك حتى ١٥ ثانية. | Finding the location. This can take up to 15 seconds. |
| يستمر البحث أثناء متابعة الإعداد. | The search goes on while setup continues. |
| لم يُسمح بالوصول إلى الموقع | Location access is not allowed |
| اختيار مدينة يكفي للمواقيت والقبلة. المصحف والأذكار والحديث تعمل بلا موقع. | A city is enough for the times and the qibla. The mushaf, adhkar and hadith work without a location. |
| إعدادات الهاتف | Device settings |
| خدمة الموقع متوقفة في الهاتف | Location is off on this device |
| تعذّر تحديد الموقع خلال ١٥ ثانية | No location found in 15 seconds |
| إعادة المحاولة | Try again |

#### اختيار مدينة (City list)

route. Phones: `launch-city`.

- **Purpose.** Set the location without the location permission.
- **Main action.** Tapping a city. It applies at once and goes on.
- **Entry.** اختيار مدينة on step 2, on اليوم, on المواقيت and on القبلة.
- **Layout.** Search on top, then the country, then its cities with the largest first. A governorate is written only where it helps. No big name, because the city names are the content.
- **Gestures.** Tap a row to choose. Scroll the list. Back returns with nothing changed.
- **One hand.** The list fills the lower half. The search field is at the top, as on every search in the app.
- **Accessibility.** Rows are buttons read as city, then governorate. The number of matches is announced after typing stops.
- **New data or logic.** New: a bundled city list with coordinates, Arabic and English names, governorate and English country (the automatic method depends on it). A manual city was a recorded non-goal, so the owner must approve it. A chosen city must not be replaced by a silent location refresh.

| State | What happens | Copy |
|---|---|---|
| At rest | The country follows the region of the phone. | مصر |
| Typing | Matches from all countries in Arabic or English, each with its country. | البحث عن مدينة |
| No match | Says so and offers the nearest way out. | لا توجد مدينة بهذا الاسم. تكفي أقرب مدينة كبيرة. |
| Country | The country row swaps the list for the countries in the same page. | الدولة |
| A city is already set | Its row carries a check mark and is read as chosen. | المدينة الحالية |
| No connection | The list and its search work. Only the times wait. | تظهر المواقيت عند توفّر الاتصال. |
| Large text | The governorate moves under the city name. |  |

| Arabic | English |
|---|---|
| اختيار مدينة | Choose a city |
| البحث عن مدينة | Search for a city |
| تُرسل إحداثيات المدينة وحدها، لا موقع الهاتف. | Only the city coordinates are sent, not the device location. |
| الدولة | Country |
| مصر | Egypt |
| لا توجد مدينة بهذا الاسم. تكفي أقرب مدينة كبيرة. | No city with this name. The nearest large city is enough. |

#### الأذان (Step 3: adhan)

route. Phones: `launch-adhan`, `launch-adhan-denied`, `launch-exact`, `launch-large`.

- **Purpose.** Choose one alert for the five prayers before the phone asks for permission.
- **Main action.** تفعيل الأذان, تفعيل النغمة or متابعة, following the choice.
- **Entry.** Step 2, answered or skipped.
- **Layout.** Same name, line and button places as the two steps before. The choice comes first, and the sentence about the coming prompt stands right above the button.
- **Gestures.** Tap a row to choose. Back returns to step 2. Only تفعيل opens the OS prompt.
- **One hand.** Three full rows and the button are in the lower half.
- **Accessibility.** Radio group named «التنبيه عند دخول وقت الصلاة», whole rows are targets. Results are announced and focus moves to the notice.
- **New data or logic.** ليس الآن and setup skipped must store no alerts; today they leave the adhan on for five prayers. The reminder, ringing in silent mode and the strip leave first run and live in Settings.

| State | What happens | Copy |
|---|---|---|
| Adhan chosen | The default. The button asks for the permission. | تفعيل الأذان |
| Tone chosen | The button follows the choice. | تفعيل النغمة |
| No alert chosen | The sentence about the prompt goes away, no prompt opens and alerts are stored as off. | متابعة |
| No location yet | The sentence says when the alerts begin. | يبدأ التنبيه بعد تحديد الموقع أو اختيار مدينة. |
| Allowed | Setup ends and اليوم opens. The line of the steps becomes the line of the day, or a plain fade when the times are missing. |  |
| Not allowed | The cause and what is kept. The choice can still change. | الإشعارات غير مسموحة |
| Allowed later in phone settings | The notice goes away on return and إنهاء الإعداد stays. | أذان |
| Exact alarms off (Android) | Shown only when notifications are allowed and exact alarms are not. Never on iOS, never when بلا تنبيه is chosen. | المنبهات الدقيقة |
| Exact alarms allowed on return | The row turns to مسموحة and the button becomes إنهاء الإعداد. | مسموحة |
| ليس الآن | Ends setup with no alerts and no prompt. | ليس الآن |
| Large text | The page scrolls, the labels under the line grow with the text and the big name stops at 1.25. |  |

| Arabic | English |
|---|---|
| الأذان | Adhan |
| التنبيه عند دخول وقت كل صلاة من الصلوات الخمس. | An alert when the time of each of the five prayers begins. |
| يصمت عندما يكون الهاتف صامتًا | Silent when the phone is silent |
| نغمة | Notification tone |
| نغمة الإشعارات في الهاتف | The usual tone of the phone |
| بلا تنبيه | No alert |
| المواقيت داخل التطبيق فقط | Times inside the app only |
| سيطلب الهاتف بعد ذلك السماح بالإشعارات. تنبيه كل صلاة والتذكير قبلها في الإعدادات. | The phone will then ask to allow notifications. The alert of each prayer and the reminder before it are in Settings. |
| تفعيل الأذان | Turn on adhan |
| تفعيل النغمة | Turn on tone |
| متابعة | Continue |
| ليس الآن | Not now |
| الإشعارات غير مسموحة | Notifications are not allowed |
| لا يصدر الأذان قبل السماح بها. الاختيار محفوظ. | The adhan cannot sound until they are allowed. The choice is saved. |
| إنهاء الإعداد | Finish setup |
| فتح إعدادات الهاتف | Open device settings |
| ينطلق الأذان في وقته تمامًا بعد السماح بالمنبهات الدقيقة. من دونها قد يتأخر. | The adhan starts exactly on time once exact alarms are allowed. Without them it may be late. |
| المنبهات الدقيقة | Exact alarms |
| بعد الرجوع من إعدادات الهاتف تظهر النتيجة هنا. | The result shows here on return from device settings. |
| المتابعة بلا هذا الإذن | Continue without this permission |

#### تعذّر فتح البيانات (Start-up failure)

state. Phones: `launch-failure`.

- **Purpose.** Say what happened, that nothing was deleted, and give one way on.
- **Main action.** إعادة المحاولة (solid).
- **Entry.** Storage throws while the app starts. Today this is an empty screen forever.
- **Layout.** The mark and its line stay from the splash, in ink because nothing is happening now. The facts follow, and the two rows of help sit above the button.
- **Gestures.** None beyond the button. Back leaves the app.
- **One hand.** The only button is at the bottom.
- **Accessibility.** Announced as an alert, with focus on the heading. Large text scrolls and the button stays.
- **New data or logic.** New: catch storage errors at start and allow a retry. The silent deletion of a damaged settings file must stop, or this text is not true.

| State | What happens | Copy |
|---|---|---|
| First failure | The drawn phone. | تعذّر فتح بيانات التطبيق |
| Trying again | The button shows its working state and cannot be tapped twice. | إعادة المحاولة |
| Opened | Goes on to setup or اليوم with no extra message. |  |
| Storage is known to be full | Only when the system reports it, the sentence names it. | مساحة الهاتف ممتلئة. يلزم إخلاء بعض المساحة. |
| Settings not readable yet | Theme and language follow the phone. |  |

| Arabic | English |
|---|---|
| تعذّر فتح بيانات التطبيق | The app data could not be opened |
| لم يُحذف شيء من المحفوظات أو مواضع القراءة أو الإعدادات. | Nothing was deleted from the saved items, reading places or settings. |
| إذا تكرّر ذلك | If this repeats |
| إعادة تشغيل الهاتف، ثم التأكد من وجود مساحة خالية. | Restart the phone, then check that there is free space. |
| حذف التطبيق يمحو المحفوظات | Deleting the app erases the saved items |
| لا حاجة إليه لحل المشكلة. | It is not needed to solve the problem. |
| إعادة المحاولة | Try again |

### اليوم (Today)

The answer at launch: which prayer it is, what comes next, what is due now, and the very lines where reading stopped.

#### اليوم (Today)

tab. Phones: `today-day`, `today-dawn`, `today-forenoon`, `today-night`, `today-scrolled`, `today-finding`, `today-nolocation`, `today-stale`, `today-notimes`, `today-large`, `today-english`.

- **Purpose.** Says which prayer it is, what comes next, what is due now and where reading stopped, with no taps.
- **Main action.** متابعة القراءة (بدء القراءة when nothing was read). It is the only solid button and sits in the lower half.
- **Entry.** First tab. Opens at launch, from the prayer strip, and with system back from the root of the other tabs.
- **Layout.** Top bar: Hijri date, then Gregorian date and city as one button to the location sheet, then القبلة, بحث, الإعدادات. Below: the prayer name, one phrase with the next prayer's alert, the day line with six named teeth, the adhkar that are due, the two real mushaf lines at the last place, the continue and listen buttons, the الحفظ flag row, the hadith of the day. The gaps above the fold stretch by up to 8px each, so the first screen ends after a whole block. When no prayer is known, the surah name takes the place of the prayer name.
- **Gestures.** Tap the prayer region for المواقيت. Tap a due set to start it. Tap the mushaf lines or the button to open the reader. Vertical scroll pins the compact prayer band; tapping the اليوم tab again scrolls to the top.
- **One hand.** Continue and listen are in the thumb area. Search, qibla and settings are at the top because they are used less often here.
- **Accessibility.** The prayer region is one link read as a sentence: «المواقيت. الآن الجمعة. العصر ٢:٤٣ م، بعد ساعتين و٢٣ دقيقة، التنبيه نغمة». The line itself is hidden from screen readers. The time left is not announced on each change; a new prayer is announced once. Every target is at least 48px.
- **New data or logic.** Next prayer must skip sunrise, and three periods need a rule: sunrise to Dhuhr, after Isha, midnight to Fajr. Gregorian date, formatted on the device. The place name saved with each cached month of times, for the stale notice. The alert setting of the next prayer, read on this page. A small image of the last ayah's lines, made once and cached, instead of decoding the full page at launch. First ayah of a page, for a last read without an ayah. Hadith of the day must load without prayer times. Due adhkar come from the adhkar branch, not merged yet. Playback that starts from the last ayah without opening the reader.

| State | What happens | Copy |
|---|---|---|
| prayer is current | The big name is the prayer. The phrase gives the next one, its time and the time left. The dot stands at the clock time. | العصر ٢:٤٣ م، بعد ساعتين و٢٣ دقيقة |
| Fajr, until sunrise | The phrase says when Fajr ends; a second line names the next prayer and its alert. Sunrise is a tooth, never the next prayer. | ينتهي وقت الفجر ٦:٤٨ ص، بعد ساعة و١٦ دقيقة / الصلاة التالية الجمعة ١١:٥٥ ص |
| sunrise to Dhuhr | No prayer is current. The big name is the next one, the dot stands between two teeth and no label is heavy. | يدخل وقت الجمعة ١١:٥٥ ص، بعد ساعتين و٤٥ دقيقة |
| after Isha | The day and its date stay. The phrase points to tomorrow's Fajr. | الفجر غدًا ٥:١٥ ص، بعد ١٠ ساعات و٥ دقائق |
| midnight to Fajr | The name stays العشاء, the date is the new day's, the dot stands before the first tooth. | الفجر ٥:١٥ ص، بعد ٣ ساعات |
| last ten minutes | The time left changes every second with fixed-width digits. Before that it changes once a minute. | بعد ٩:٥٩ |
| a prayer time arrives | Name, phrase and dot change together, with no animation when reduced motion is on. |  |
| one adhkar set due | One row under the day line with the count, or with the place when it was started. | وقتها الآن، ١٠ أذكار / وقتها الآن، الذكر ٧ من ١٣ |
| two adhkar sets due | Both share one block with one caption: after prayer first (one hour after each prayer), then the timed set. At large text the two stack. | وقتها الآن |
| another timed set left in progress | It takes the free place, with its position and without «وقتها الآن». | الذكر ٧ من ١٠ |
| no adhkar due, or the adhkar list failed | The row is absent and nothing takes its place. |  |
| adhkar still loading | The row keeps its height with a skeleton, only when a set can apply. |  |
| scrolled | The big name leaves and a compact band is pinned under the top bar. Its short line runs from the current prayer to the next, and both ends are named by the text above them. | الجمعة / بعد ساعتين و٢٣ دقيقة / العصر ٢:٤٣ م |
| recitation active | The mini player docks above the navigation. The listen button beside متابعة القراءة leaves, so there is one play control. |  |
| last read is a page without an ayah | The lines are the first ayah of that page and the label names only the surah and the page. | سورة الكهف / صفحة ٢٩٤ |
| long ayah at the last place | At most two whole lines are shown, never a cut line. The heading names the ayah. |  |
| nothing read yet | الفاتحة takes the place of the last read and the button changes. | بدء القراءة |
| no فاصل placed | The flag row is absent. Only الحفظ is shown here; الورد is the reading place above. |  |
| finding the location, first time | The line has its six names but no dot, and times are skeletons. The city list is offered at once. Reading and hadith work. | جارٍ تحديد الموقع / اختيار مدينة |
| loading times, location known | Same drawing with the city in the top bar and other words. | جارٍ تحميل المواقيت |
| no location (skipped, denied, blocked, service off or not found) | One row at the top opens the location sheet, which names the exact cause. Reading leads with its own name. No permission prompt appears without a tap. | المواقيت، تظهر بعد تحديد الموقع أو اختيار مدينة |
| times not updated | Old times stay, and the notice names the place they belong to and why they are old. The city in the top bar falls back to the country when its name could not be fetched. Retry, or automatic on the next opening. | مواقيت القاهرة، قبل تغيّر الموقع / لم تُحدَّث لعدم الاتصال بالإنترنت |
| times not updated, method or school changed | Same notice with the other cause. | مواقيت بحساب المواقيت السابقة / لم تُحدَّث لعدم الاتصال بالإنترنت |
| times could not load | The notice takes the place of the prayer region. The first line is the real cause: no connection, a slow server, a server error. The Hijri date goes too, because it comes with the times. | تعذّر تحميل المواقيت / لا يوجد اتصال بالإنترنت. القراءة والأذكار متاحتان من دونه. |
| offline with saved times | Looks normal, because the saved times are right. |  |
| location issue, but a location is saved | The page stays normal. The cause and its fix are inside the location sheet. |  |
| notifications off while an alert is on | A plain notice under the day line with one action and a close control; closing it is remembered. | الإشعارات غير مسموحة، فلن يصل الأذان / السماح |
| hadith of the day loading | The heading with two skeleton lines. |  |
| hadith of the day unavailable | The whole block is hidden, heading included. No error and no empty heading. It loads without waiting for the prayer times. |  |
| large text (over 1.3, or labels that do not fit) | The day line stands upright beside six full rows, still one continuous line with the dot at the clock time. The big name has no kashida. Each row except الشروق opens that prayer's alert sheet. |  |
| English | Mirrored layout, Latin digits, English names. Mushaf lines and the hadith text stay Arabic and right to left. | Asr 2:43 PM, in 2 h 23 min |
| dark and sepia | Same drawing from tokens. The mushaf lines take the ink of the theme. |  |

| Arabic | English |
|---|---|
| متابعة القراءة | Continue reading |
| بدء القراءة | Start reading |
| استماع من الآية ١٠ | Listen from ayah 10 |
| حديث اليوم | Hadith of the day |
| وقتها الآن، ١٠ أذكار | Now, 10 adhkar |
| الصلاة التالية الجمعة ١١:٥٥ ص | Next prayer Jumu’ah 11:55 AM |
| ينتهي وقت الفجر ٦:٤٨ ص، بعد ساعة و١٦ دقيقة | Fajr ends 6:48 AM, in 1 h 16 min |
| يدخل وقت الجمعة ١١:٥٥ ص، بعد ساعتين و٤٥ دقيقة | Jumu’ah begins 11:55 AM, in 2 h 45 min |
| الفجر غدًا ٥:١٥ ص، بعد ١٠ ساعات و٥ دقائق | Fajr tomorrow 5:15 AM, in 10 h 5 min |
| أذان / نغمة / بلا تنبيه | Adhan / Tone / No alert |
| جارٍ تحديد الموقع | Finding the location |
| جارٍ تحميل المواقيت | Loading prayer times |
| المواقيت، تظهر بعد تحديد الموقع أو اختيار مدينة | Prayer times, shown after finding the location or choosing a city |
| مواقيت القاهرة، قبل تغيّر الموقع | Times for Cairo, before the location changed |
| لم تُحدَّث لعدم الاتصال بالإنترنت | Not updated: no internet connection |
| تعذّر تحميل المواقيت | Prayer times could not load |
| لا يوجد اتصال بالإنترنت. القراءة والأذكار متاحتان من دونه. | No internet connection. Reading and adhkar work without it. |
| استغرق الخادم وقتًا طويلًا في الرد. | The server took too long to respond. |
| إعادة المحاولة | Try again |

#### الموقع (Location)

sheet. Phones: `today-location`.

- **Purpose.** Shows which place the times and the qibla use, and changes it.
- **Main action.** تحديث الموقع. The label follows the cause when there is one.
- **Entry.** The date and city in the top bar of اليوم, the «المواقيت» row when there is no location, and the city on المواقيت.
- **Layout.** City and country, then the two ways to change them, then the calculation method in use as a row, then the privacy line. No last-updated time, because the app does not store one.
- **Gestures.** Swipe down, tap outside or the X closes. The method row leaves the sheet and pushes the method page.
- **One hand.** Everything except the X is in the lower half.
- **Accessibility.** Focus lands on the title and returns to the city in the top bar. The result of an update is announced.
- **New data or logic.** A bundled city list, because the city-name service does not allow live search. A flag for a place picked by hand, so a refresh does not replace it. The name of the method that the automatic choice resolved to.

| State | What happens | Copy |
|---|---|---|
| location known | City and country with both actions. | القاهرة، مصر |
| city name missing | The country alone. With neither, a plain name. | مصر / الموقع الحالي |
| updating | The button shows progress and ignores another tap. اختيار مدينة stays available. | جارٍ تحديد الموقع |
| updated | The sheet shows the place and a short message confirms it. A move under 20 km keeps the saved place. | تم تحديث الموقع |
| not found | An inline notice; the saved place stays. | تعذّر تحديد الموقع. بقي الموقع المحفوظ كما هو. |
| no location yet | The title line gives the reason for the request. | لا موقع محفوظ / تحديد الموقع |
| permission denied | The button asks the OS, only on this tap. | الوصول إلى الموقع متوقف / تفعيل الموقع |
| permission blocked | The button opens the app's OS settings. | الوصول إلى الموقع غير مسموح / فتح الإعدادات |
| location service off | The button opens the device's location settings. | خدمة الموقع متوقفة / فتح الإعدادات |
| city picked by hand | The place is marked, and تحديث الموقع returns to the device location. | القاهرة، مصر / مدينة مختارة |
| choosing a city | Pushes the city list page; it is not a second sheet. | اختيار مدينة |
| method chosen by hand | The row names the method without «اختيار تلقائي». | أم القرى (مكة) |

| Arabic | English |
|---|---|
| الموقع | Location |
| المواقيت والقبلة محسوبتان لهذا الموقع | Prayer times and qibla are calculated for this location |
| تحديث الموقع | Update location |
| اختيار مدينة | Choose a city |
| حساب المواقيت | Calculation method |
| الهيئة المصرية العامة للمساحة، تلقائي | Egyptian General Authority, automatic |
| يُرسل موقع مقرّب إلى نحو كيلومتر إلى خدمة المواقيت وخدمة أسماء المدن. | An approximate location is sent to the prayer-times and city-name services. |
| تم تحديث الموقع | Location updated |
| تعذّر تحديد الموقع. بقي الموقع المحفوظ كما هو. | Location not found. The saved one is unchanged. |

#### لم يصل تنبيه الفجر (Alert did not arrive)

sheet. Phones: `today-missed`.

- **Purpose.** Tells the truth about one failed alert and leads to the fix.
- **Main action.** إصلاح الآن, which opens حالة التنبيهات.
- **Entry.** Rises by itself over اليوم on Android after the app finds an alert that did not arrive or came late. One at a time, once per event.
- **Layout.** Title with the prayer, its time and the likely reason, where the fix is, one solid button, one text button. No warning colour, because nothing is dangerous.
- **Gestures.** Swipe down, tap outside or back equals لاحقًا.
- **One hand.** Both buttons are at the bottom.
- **Accessibility.** The title is announced as a dialog and focus lands on it. The order is title, reason, إصلاح الآن, لاحقًا.
- **New data or logic.** The planned time and the delay of the missed alert, passed to the sheet.

| State | What happens | Copy |
|---|---|---|
| missed | Missed goes before late, and the most recent is named. | لم يصل تنبيه الفجر |
| late | Same sheet with the delay in minutes. | تأخّر تنبيه الفجر ٤٠ دقيقة |
| Xiaomi, Redmi, POCO | The reason names two settings, and earlier confirmations are cleared. | أوقف النظام التطبيق في الخلفية غالبًا. إعدادان في الهاتف يمنعان تكرار ذلك. |
| other phones | The reason stays a possibility, because the app cannot know it. | قد يكون النظام أوقف التطبيق أو أخّره. |
| alerts improved, once for people who updated | Same sheet shape before the other two. مراجعة الإعدادات opens الأذان والتذكيرات. | تحسينات في تنبيهات الصلاة / يتبع الأذان الآن وضع الهاتف الصامت. / مراجعة الإعدادات / لاحقًا |
| another sheet is open, or another page is on top | It waits until اليوم is free. It never opens over a sheet. |  |
| iOS | Never shown, because iOS cannot report a missed alert. |  |

| Arabic | English |
|---|---|
| لم يصل تنبيه الفجر | The Fajr alert did not arrive |
| كان موعده ٥:١٥ ص. قد يكون النظام أوقف التطبيق أو أخّره. | It was due at 5:15 AM. The system may have stopped or delayed the app. |
| تبيّن صفحة حالة التنبيهات ما يلزم تغييره. | The alert status page shows what to change. |
| إصلاح الآن | Fix now |
| لاحقًا | Later |

### المواقيت والقبلة (Prayer times and qibla)

The day as rows, with each alert beside its time. The row you are in is open. The month is behind the calendar.

#### المواقيت (Prayer times)

route. Phones: `times-day`, `times-night`, `times-blocked`, `times-stale`, `times-nolocation`, `times-large`.

- **Purpose.** Read any time of the day in one scan and reach the alert of any prayer in one tap.
- **Main action.** Tap a prayer row to open its alert. No solid button in the normal state.
- **Entry.** The prayer region on اليوم, or a tap on an adhan or reminder notification.
- **Layout.** Title with both dates, a strip of days, then six full rows of name, time and alert. The current row is open with the big name, the time left and a line from this prayer to the next. The foot names the city and the resolved method, with القبلة beside it. A stretched name that leaves less than 16 px beside the time column loses its kashida, as at 360 wide.
- **Gestures.** Vertical scroll. Tapping a day, or swiping sideways, changes the day. Tapping a row opens the alert; the city and method foot opens location and method settings. The foot opens the الموقع sheet, which holds the method row.
- **One hand.** Every row is a full-width target and القبلة is above the bottom bar. The calendar icon is at the top because it is used rarely.
- **Accessibility.** Each row is one button read as name, time, alert. The open row also reads the time left; the line itself is hidden from screen readers. Sunrise is plain text because it has no alert. The dot is never the only sign of now.
- **New data or logic.** One shared rule for the current prayer, used by every surface Other days read from the stored times Place name stored with the times Resolved name of the automatic method Notification permission state on this screen Gregorian date Manual city list

| State | What happens | Copy |
|---|---|---|
| Prayer is current | Its row is open; the dot ends the thick part of the line. | العصر بعد ساعتين و٢٣ دقيقة |
| Fajr to sunrise | الفجر is open and the line ends at الشروق. | ينتهي وقت الفجر ٦:٤٨ ص، بعد ساعة و١٦ دقيقة |
| Sunrise to Dhuhr | No prayer is current. The next prayer’s row is open and the dot stands between the teeth. | يدخل وقت الظهر ١١:٥٥ ص، بعد ساعتين و٤٥ دقيقة |
| After Isha | العشاء stays open and tomorrow’s Fajr gets its own row under it. | الفجر غدًا · الفجر بعد ١٠ ساعات و٥ دقائق |
| Midnight to Fajr | The name stays العشاء, the date is the new day’s, and the dot stands before the first tooth. | الفجر ٥:١٥ ص، بعد ٣ ساعات |
| Last ten minutes | The time left shows seconds; otherwise it changes once a minute. | العصر بعد ٩:٤٢ |
| Another day | Six equal rows, no open row and no dot. The strip offers only days that are on the phone. | السبت ٢٦ |
| Friday | The Dhuhr row is named الجمعة. | الجمعة |
| Loading | Real prayer names with skeleton times; no dot and no big name. |  |
| Loading failed, nothing stored | Names without times and one action. The rest of the app still works. | تعذّر تحميل المواقيت لعدم الاتصال بالإنترنت · إعادة المحاولة |
| Tomorrow not stored after Isha | The Fajr row is marked as approximate until the times load. | الفجر غدًا نحو ٥:١٥ ص |
| Stale: another place | One notice names the place of the times; the phrase and the foot name it too. Alerts follow the same times. | مواقيت القاهرة، قبل تغيّر الموقع |
| Stale: place name unknown | Used when the stored times carry no name. No city is guessed. | مواقيت آخر موقع محفوظ |
| Method or Asr school just changed | Old times stay and are marked until the new ones load. | المواقيت بالطريقة السابقة إلى حين التحديث |
| Alert off | Bell with a stroke and its words. | بلا تنبيه |
| Alert vibrates or is silent | Its own icon and word, never the speaker. | اهتزاز · بلا صوت |
| Notifications blocked by the phone | Every alert reads «لا يصل»; one notice carries the way out. The button asks the OS, or opens phone settings after a refusal. | الإشعارات غير مسموحة في الهاتف · السماح بالإشعارات |
| Alert status unknown | Chosen sounds stay visible and a line says that delivery could not be checked. | تعذّر التحقق من حالة التنبيهات |
| Exact alarms denied | A notice that leads to حالة التنبيهات. | قد يتأخر الأذان: المنبهات الدقيقة غير مسموحة |
| No location: denied | Two ways; «تحديد الموقع» opens the OS prompt. | تحديد الموقع · اختيار مدينة |
| No location: blocked or location off | The first button opens the matching phone settings page. | فتح إعدادات الهاتف · اختيار مدينة |
| No location: no fix | Says that the fix failed; the first button tries again. | تعذّر تحديد الموقع · إعادة المحاولة · اختيار مدينة |
| Location result | A snackbar after the action. None when phone settings were opened. | تم تحديث الموقع · تعذّر تحديد الموقع · الوصول إلى الموقع متوقف |
| Text scale above 1.3 | Each row takes two lines, the big name loses its kashida and القبلة takes the full width. |  |
| Mini player docked | It sits above the bottom bar and the page scrolls under it; nothing is removed. |  |

| Arabic | English |
|---|---|
| المواقيت | Prayer times |
| العصر بعد ساعتين و٢٣ دقيقة | Asr in 2 hours 23 minutes |
| نهاية وقت الفجر | End of Fajr |
| الفجر غدًا | Fajr tomorrow |
| أذان | Adhan |
| نغمة | Tone |
| اهتزاز | Vibrate |
| بلا صوت | Silent |
| بلا تنبيه | No alert |
| لا يصل | Not delivered |
| الإشعارات غير مسموحة في الهاتف | Notifications are not allowed on this phone |
| لا يصل أذان ولا تذكير. المواقيت صحيحة، واختيارات التنبيه محفوظة. | No adhan or reminder arrives. The times are correct and the alert choices are kept. |
| السماح بالإشعارات | Allow notifications |
| مواقيت القاهرة، قبل تغيّر الموقع | Times for Cairo, before the location changed |
| تعذّر تحميل مواقيت الموقع الجديد لعدم الاتصال بالإنترنت. التنبيهات تتبع هذه المواقيت إلى حين التحديث. | The new location’s times could not load without internet. Alerts follow these times until they update. |
| إعادة المحاولة | Try again |
| المواقيت تحتاج إلى موقع | Prayer times need a location |
| يُستخدم الموقع لحساب المواقيت واتجاه القبلة ومعرفة اسم المدينة، ويُرسل مقرّبًا إلى نحو كيلومتر. المصحف والأذكار والأحاديث المحفوظة تعمل بلا موقع. | The location is used only for prayer times and the Qibla. The mushaf, adhkar and saved hadiths work without it. |
| تحديد الموقع | Use current location |
| اختيار مدينة | Choose a city |

#### مواقيت الشهر (Month of prayer times)

route. Phones: `times-month`.

- **Purpose.** Compare days and find a time later in the month, sunrise included.
- **Main action.** Tap a day to open it on المواقيت.
- **Entry.** The calendar icon on المواقيت.
- **Layout.** Weekday, Gregorian day, Hijri day and six times per row, starting at the first stored day. Today is open, with its line aligned to the columns and the big name below. The next month follows in the same scroll.
- **Gestures.** Vertical scroll; the column heads stay in place. Tapping a day opens it.
- **One hand.** Rows are full width and 48 high; back is the system gesture.
- **Accessibility.** Each day is read as one sentence with prayer names. The table has real column headers. Sunrise is lighter in tone but also named in its head.
- **New data or logic.** Month view over the stored calendar Loading of a later month on demand Times in the mockup other than 25 December are samples

| State | What happens | Copy |
|---|---|---|
| Today open | The open row holds the line, the big name and the time left. | الجمعة · العصر بعد ساعتين و٢٣ دقيقة |
| Friday | The Dhuhr cell carries the word الجمعة. | الجمعة |
| After Isha | Tomorrow’s Fajr cell is underlined and the phrase names it. | الفجر غدًا ٥:١٥ ص، بعد ١٠ ساعات و٥ دقائق |
| Loading a month | Skeleton rows under the real column heads. |  |
| Month not stored | The list ends with one action, never with empty days. | تعذّر تحميل يناير لعدم الاتصال بالإنترنت · إعادة المحاولة |
| Stale: another place | The city in the title line says that the times are older. | القاهرة، قبل تغيّر الموقع |
| Narrow phone or text scale above 1.3 | Each day becomes a block: the date, then six named times in two columns. |  |

| Arabic | English |
|---|---|
| ديسمبر ٢٠٢٦ | December 2026 |
| القاهرة، جمادى الآخرة ورجب ١٤٤٨ | Cairo, Jumada al-Akhirah and Rajab 1448 |
| يناير ٢٠٢٧ | January 2027 |

#### تنبيه الصلاة (Prayer alert)

sheet. Phones: `times-alert`, `times-alert-off`.

- **Purpose.** Decide what happens at the time of one prayer and before it.
- **Main action.** Every change applies at once; the X closes. No solid button.
- **Entry.** A prayer row on المواقيت, or on الأذان والتذكيرات. At large text, also a full prayer row on اليوم.
- **Layout.** The prayer in the title, a line between its two moments, then the switch, the four sounds with a preview beside each, ring in silent with its warning, the reminder with its arrival time, and «تطبيق على كل الصلوات» as text.
- **Gestures.** Drag down, tap outside or X to close. The sheet scrolls when it does not fit.
- **One hand.** Switches and sounds are full-width rows, and all of them sit in the lower five sixths of the screen.
- **Accessibility.** Rows carry the switch and radio roles with a checked state. Chips read «قبل الصلاة بـ١٥ دقيقة». Arrival time is announced after a change. Inert controls are reported as disabled and the reason comes before them.
- **New data or logic.** Apply one prayer’s values to all five, with undo Sound previews in the sheet itself, with a failure state

| State | What happens | Copy |
|---|---|---|
| On | All controls work. | عند دخول وقت العصر |
| Preview playing | Play becomes stop; choosing a sound never closes the sheet. The preview stops with the sheet. | معاينة الآن · إيقاف المعاينة |
| Preview failed | The words stand under the sound; the choice is not changed. | تعذّر تشغيل المعاينة |
| Off | The rest is inert, says why and keeps its values. | بقية الخيارات متوقفة مع التنبيه |
| Sound is not adhan | Ring in silent is inert and its value is kept. | متاح مع الأذان فقط |
| Reminder off | Minutes and reminder sound are hidden, and the line keeps one tooth. | تذكير قبل الصلاة |
| Other duration | «أخرى» swaps the chips for a stepper from 1 to 60 in the same place. | من دقيقة إلى ٦٠ دقيقة |
| Reminder sound | The lower part of the sheet swaps to the sound choice; no second sheet. | نغمة · اهتزاز · بلا صوت |
| Applied to all prayers | An undo line takes the place of the action and restores the five former values. | طُبِّق على كل الصلوات · تراجع |
| Opened on Friday from الجمعة | A line under the title states the reach of the choice. | يشمل هذا الاختيار صلاة الظهر كل يوم |
| Fajr | The adhan is the Fajr recording and previews as such. | أذان الفجر |
| Blocked by the phone | The notice of المواقيت stands first; choices can still be changed. | الإشعارات غير مسموحة في الهاتف |
| No times today | Clock times and the line are hidden; everything else works. |  |
| iPhone | No vibrate, ring in silent or preview rows; the adhan is named as a clip. | مقطع من الأذان |

| Arabic | English |
|---|---|
| تنبيه العصر | Asr alert |
| التذكير ٢:٢٨ م | Reminder 2:28 pm |
| العصر ٢:٤٣ م | Asr 2:43 pm |
| تنبيه وقت الصلاة | Prayer-time alert |
| عند دخول وقت العصر | When Asr begins |
| أذان | Adhan |
| نغمة | Tone |
| نغمة الإشعارات في الهاتف | The phone’s notification tone |
| اهتزاز | Vibrate |
| بلا صوت | Silent |
| يظهر الإشعار دون صوت | The notification appears without sound |
| معاينة الآن | Previewing |
| يرن حتى في الوضع الصامت | Ring even in silent mode |
| بصوت المنبّه، فقد يرن في اجتماع أو في المسجد رغم «عدم الإزعاج». | Uses the alarm volume, so it may ring through Do Not Disturb, in a meeting or at the mosque. |
| تذكير قبل الصلاة | Reminder before prayer |
| قبل العصر بـ١٥ دقيقة، عند ٢:٢٨ م | 15 minutes before; the reminder arrives at 2:28 pm |
| أخرى | Other |
| صوت التذكير | Reminder sound |
| تطبيق على كل الصلوات | Apply to all prayers |
| لا أذان ولا تذكير لصلاة العصر | No adhan or reminder for Asr |
| بقية الخيارات متوقفة مع التنبيه | The other options are off with the alert |
| الاختيارات محفوظة، وتعود كما كانت عند تفعيله. | The choices are kept and return when it is turned on. |

#### القبلة (Qibla)

route. Phones: `qibla-turn`, `qibla-aligned`, `qibla-calibrate`, `qibla-nosensor`, `qibla-nolocation`.

- **Purpose.** Turn towards the Qibla without reading a compass.
- **Main action.** Turn the phone until the line is straight. No button.
- **Entry.** القبلة in the top bar of اليوم, or at the foot of المواقيت.
- **Layout.** One thick line comes from the foot of the drawing, bends towards the Qibla and carries a gap and a square block. An empty frame stands straight ahead. The big word names the side to turn to; bearing and distance stay below. North is not drawn.
- **Gestures.** Turning the phone is the only gesture. The drawing takes the shortest way round.
- **One hand.** Nothing has to be pressed. The phone is held flat, in portrait or landscape.
- **Accessibility.** The drawing never mirrors: right is right in Arabic and English. Side and degrees are spoken when they change by 10 degrees or more, and alignment is spoken once. Aligned is told by the straight line, the filled frame, the check and the words, not only by colour. With reduced motion the line moves without easing.
- **New data or logic.** Haptic tick and spoken alignment Side and degrees left to turn Detection of a sensor that stops Manual city list

| State | What happens | Copy |
|---|---|---|
| Loading | Frame and foot line with skeleton facts; no direction. |  |
| Turning right or left | The line bends to that side with a short arrow; the degrees fall as the phone turns. | اليمين · اليسار · تدوير الهاتف ٤٠ درجة حتى يستقيم الخط |
| Behind | Beyond 150 degrees the word changes and the line folds back. | الخلف |
| Aligned, within 5 degrees | The line snaps straight, the block fills the frame, the zone turns to ink, and a check stands beside the words. One haptic tick on entering; leaving needs 7 degrees. | في اتجاه القبلة |
| Needs calibration | The direction is withdrawn and the movement is drawn. It comes back by itself when accuracy returns, never as aligned before that. | معايرة · البوصلة غير دقيقة الآن |
| Compass stopped sending | After 4 seconds without a reading the last direction is removed. | توقفت قراءة البوصلة · إعادة تشغيل البوصلة |
| No sensor | Direction in words and degrees on a flat line from north round to north. No instruction to turn. | لا توجد بوصلة في هذا الهاتف |
| City name missing | Everything works; the title line has no city. | الموقع الحالي |
| Permission removed, location saved | Works from the saved location and names it. | محسوب من القاهرة، مصر |
| No location: denied | Two ways; «تحديد الموقع» opens the OS prompt. | تحديد الموقع · اختيار مدينة |
| No location: blocked or location off | The first button opens the matching phone settings page. | فتح إعدادات الهاتف · اختيار مدينة |
| No location: no fix | Says that the fix failed; the first button tries again. | تعذّر تحديد الموقع · إعادة المحاولة · اختيار مدينة |
| Location result | A snackbar after the action. None when phone settings were opened. | تم تحديث الموقع · تعذّر تحديد الموقع · الوصول إلى الموقع متوقف |

| Arabic | English |
|---|---|
| القبلة | Qibla |
| اليمين | Right |
| تدوير الهاتف ٤٠ درجة حتى يستقيم الخط | Turn the phone 40 degrees until the line is straight |
| في اتجاه القبلة | Facing the Qibla |
| الخط مستقيم والهاتف نحو مكة المكرمة | The line is straight and the phone points to Makkah |
| معايرة | Calibrate |
| البوصلة غير دقيقة الآن. تحريك الهاتف على مسار من حلقتين، كما في الرسم، يضبطها. | The compass is not accurate now. Moving the phone along two loops, as drawn, corrects it. |
| إعادة تشغيل البوصلة | Restart the compass |
| لا توجد بوصلة في هذا الهاتف | This phone has no compass |
| الاتجاه محسوب من الموقع، وهو صحيح بلا بوصلة. | The direction is calculated from the location and is correct without a compass. |
| جنوب شرقي | South-east |
| ١٣٦ درجة من الشمال، مع عقارب الساعة | 136 degrees from north, clockwise |
| إلى مكة المكرمة · ١٢٨٧ كم | To Makkah · 1,287 km |
| محسوب من · القاهرة، مصر | Calculated from · Cairo, Egypt |
| القبلة تحتاج إلى موقع | The Qibla needs a location |
| يُحسب الاتجاه على الهاتف من الموقع وحده، ويبقى متاحًا بعد ذلك دون اتصال. | The direction is calculated on the phone from the location alone and stays available offline. |
| تحديد الموقع | Use current location |
| اختيار مدينة | Choose a city |

### القراءة (Reading the mushaf)

The page never moves. One slot under it changes its role: place, actions, ayah, player, undo. Only the tafsir slides the page, by whole lines, so the ayah stays in sight.

#### القراءة (Reader)

route. Phones: `reader-rest`, `reader-controls`, `reader-hint`, `reader-ayah`, `reader-tafsir`, `reader-tafsir-low`, `reader-listen`, `reader-listen-ayah`, `reader-away`, `reader-undo`, `reader-return`, `reader-night`, `reader-surah`, `reader-tafsir-offline`, `reader-failed`, `reader-landscape`, `reader-large`.

- **Purpose.** Read the printed page. Everything else waits in one fixed 68 px slot under it.
- **Main action.** استماع, solid in the slot. When a recitation is on, pause takes its place.
- **Entry.** متابعة القراءة on اليوم or المصحف; any surah, juz, page, saved ayah or فاصل; a search result; the recitation notification; the source of a dhikr.
- **Layout.** Status bar 47, head line 44, page 651, slot 68, home area 34. The slot is always there and has one role at a time, so the page never moves for controls, player or undo. When the slot is raised, page and hizb go to the second line of the head. Only the tafsir panel covers the page: it is seven lines high, and the page slides up by the fewest whole lines that keep the last line of the ayah above it. An ayah longer than eight lines keeps its first line at the top. In landscape the reader scrolls and shows the head line only. The page keeps a margin of 26 px on each side: it is 338 wide at 390 and 308 at 360, with its height in proportion, so a flag is never cut. Below 390 wide the slot’s side padding falls from 14 to 8, so the full name of the reciter fits.
- **Gestures.** Tap: controls in or out, or close the ayah. Long press on an ayah: its actions, plus tafsir when the setting is المعنى. Long press on a surah title or its basmala: the two ways to listen. Swipe: turn the page. Swipe down on the tafsir panel: close it. System back: tafsir, then ayah, then the reader.
- **One hand.** Every role of the slot sits in the lowest 102 px. The head holds only back, index, search and the page فاصل.
- **Accessibility.** Each ayah is a node with its text, number and actions, so nothing depends on the long press. Slot changes are announced politely. A margin flag has a 48 px target and one name for all flags on that ayah. The red dot has the words «تُتلى الآن» on the ayah node. Reduced motion: slot and slide change at once. The page node has the actions الصفحة التالية and الصفحة السابقة. While a screen reader or a switch control is on, two 48 px buttons with those names stand at the ends of the head line. The head title is the heading of the screen.
- **New data or logic.** Spoken ayat over the page art. Copy text: the bundled text is in simple spelling, so its source must be decided. Page-art decode failure as a state. Separate causes for tafsir and audio faults. Surah title as a long-press target. Automatic tafsir retry.

| State | What happens | Copy |
|---|---|---|
| rest | Page, place and the name of the فاصل on this page. Page and hizb open the index. | صفحة ٢٩٤ / فاصل الورد / الحزب ٣٠ |
| controls | Shown when the reader opens and after a tap; a tap or a drag hides them. They stay while a screen reader is on. | استماع، خيارات الاستماع، الفهرس، أماكني، العرض |
| first open | One line, once ever. فهمت or the first long press retires it, then the controls take the slot. | الضغط مطوّلًا على الآية لمعناها / فهمت |
| ayah selected | The head names the ayah. استماع plays from it to the end of the surah. | استماع، التفسير، فاصل، حفظ، المزيد |
| more | The slot swaps in place to مشاركة and نسخ with a back arrow. While audio plays it also holds استماع من هنا. No sheet opens. | مشاركة، نسخ، استماع من هنا |
| sajda ayah | The word joins the second line of the head on the 15 places. | سجدة |
| tafsir | The panel grows up from the slot; the actions do not move. Longer text scrolls and ends on a whole line. A step resets the scroll and may turn the page. | التفسير الميسر / الآية ٩ / الآية ١١ |
| tafsir at the ends | The step before الفاتحة ١ or after الناس ٦ is disabled. Across a surah the button names it. | الإسراء ١١١ |
| tafsir loading | Four skeleton lines at the same height; steps and actions stay usable. |  |
| tafsir offline | Says that this page was never loaded and what still works. It retries by itself when the connection returns. | تفسير هذه الصفحة غير محفوظ على الهاتف / إعادة المحاولة |
| tafsir failed | A server or reply fault has its own sentence and never blames the connection. | تعذّر تحميل التفسير. الخادم لا يستجيب الآن. / إعادة المحاولة |
| listening | The slot is the player. The red dot is beside the first line of the recited ayah, and the page turns with it. | الآية ١٠ من ١١٠ / المشغّل |
| listening to a basmala | The basmala line is tinted and the text says so. | البسملة، سورة الكهف |
| paused | The same slot with play in the place of pause. | متابعة الاستماع |
| audio loading | The solid circle shows a short ink bar and is disabled. No red. | تجهيز التلاوة |
| audio failed | Retry takes the place of play. The cause comes from the failure. المشغّل stays open to reciter and speed. | تعذّر تشغيل الآية ١٠ / إعادة المحاولة |
| ayah selected during audio | Pause keeps its place, solid. Following waits until the ayah is closed. If it is the recited ayah, the selection moves with the audio. | إيقاف مؤقت |
| away from the recitation | After a page turn by hand the audio goes on and following stops. The slot names where it is. | الآية ١٠، صفحة ٢٩٤ / العودة إلى الآية المتلوّة |
| undo | Names what was written and where, for 8 seconds, then the former role returns. The same line serves removing and saving. | وُضع فاصل المراجعة عند الآية ١٠ من سورة الكهف / تراجع |
| write failed | The old place is kept. No undo. | تعذّر الحفظ، والموضع السابق كما هو / إعادة المحاولة |
| return after a jump | Keeps the first origin through several jumps. It ends after a tap, البقاء هنا or a page turn by hand. | العودة إلى صفحة ٢٩٤ / البقاء هنا |
| download hint | Once ever, after an ayah streamed from the network. Never during an audio fault. | تنزيل السورة يتيح الاستماع دون اتصال / تنزيل / فهمت |
| surah start | From the surah title or its basmala, on every surah, الفاتحة and التوبة included. | استماع من بداية السورة / استماع إلى الصفحة كاملة |
| page loading | A page-shaped skeleton until both art layers are ready. The head and slot are already real. |  |
| page failed | Data or art could not be read. Other pages, places and listening still work, so the neighbours are offered by number. | تعذّر فتح الصفحة ٢٩٤ / إعادة المحاولة |
| night paper | تلقائي follows the app theme; a chosen paper wins. The slot, flags and red follow the paper. |  |
| scroll mode | The same pages in one vertical list. The slot covers nothing: the list ends above it. |  |
| landscape | Scroll mode whatever the setting. One head line and four whole lines of text; a tap brings the slot as one row. | سورة الكهف، صفحة ٢٩٤، الجزء ١٥، الحزب ٣٠ |
| large text | Above scale 1.3 the slot takes two rows and covers two whole lines at the foot. The page slides by two lines when the ayah is there. |  |
| offline | Text, index, places and saved ayat all work. استماع plays stored ayat and says so when an ayah is not stored. | هذه الآية غير محفوظة على الهاتف، ولا يوجد اتصال بالإنترنت |
| saved ayah on the page | A small ink heart in the margin at the first line of the ayah, on the side without the flag. It is not a target; the spoken name of the ayah ends with «محفوظة». | محفوظة |
| copied | The word نسخ changes in place for two seconds and is announced. | نُسخت الآية ١٠ من سورة الكهف |

| Arabic | English |
|---|---|
| استماع | Listen |
| التفسير | Tafsir |
| فاصل | Marker |
| حفظ / محفوظة | Save / Saved |
| المزيد | More |
| الفهرس | Index |
| أماكني | My places |
| العرض | Display |
| المشغّل | Player |
| الضغط مطوّلًا على الآية لمعناها | A long press on an ayah shows its meaning |
| فهمت | Got it |
| المصدر: التفسير الميسر، مجمع الملك فهد | Source: al-Tafsir al-Muyassar, King Fahd Complex |
| العودة إلى الآية المتلوّة | Back to the recited ayah |
| العودة إلى صفحة ٢٩٤ | Back to page 293 |
| البقاء هنا | Stay here |
| تراجع | Undo |
| استماع من بداية السورة | Listen from the start of the surah |
| استماع إلى الصفحة كاملة | Listen to the whole page |
| تفسير هذه الصفحة غير محفوظ على الهاتف | The tafsir of this page is not stored on the device |
| لا يوجد اتصال بالإنترنت. يُحمَّل التفسير مرة واحدة، ثم يبقى على الهاتف. القراءة والفواصل تعمل دون اتصال. | No internet connection. The tafsir loads once, then stays on the device. Reading and markers work offline. |
| تعذّر فتح الصفحة ٢٩٤ | Page 294 could not open |
| تعذّرت قراءة ملف الصفحة على هذا الهاتف. فاصل الورد في مكانه، وبقية الصفحات مفتوحة. | The page file could not be read on this device. The Wird marker is in place and the other pages are open. |
| إعادة المحاولة | Try again |
| خيارات الاستماع | Listening options |

#### الفهرس (Index sheet)

sheet. Phones: `reader-index`.

- **Purpose.** Go to another page, surah, juz or فاصل without leaving the reader.
- **Main action.** A row or a flag jumps at once; انتقال is enabled when the field has an answer.
- **Entry.** الفهرس in the slot; the head title; the page number or hizb.
- **Layout.** The whole mushaf is one line: thirty juz teeth, thick up to this page, with the flags hanging at their pages. It finds an area; the field under it finds an exact page. The lists fill the rest and open at the current surah or juz.
- **Gestures.** Drag the ring along the line: only the label changes, and it catches on teeth and flags. Release loads the page. Tap a flag or a row to jump. Swipe down to close.
- **One hand.** The lists are lowest and longest. The line can be used from either side, and each flag has a 48 px reach.
- **Accessibility.** The line is a slider that speaks page, surah and juz, and steps by one page. Flags are buttons with name and page. Tabs and the current row carry their state.
- **New data or logic.** Dragging along the line with a live label. Juz start pages come from the bundled tables. Surah downloads move to the المصحف tab and the player.

| State | What happens | Copy |
|---|---|---|
| open | The label names the page under the ring. The current row says so. | الكهف، صفحة ٢٩٤ / الجزء ١٥ / الحالية |
| dragging | The label follows the ring; the lists give way to one button that cancels. | الملك، صفحة ٥٦٢ / الجزء ٢٩ / البقاء في صفحة ٢٩٤ |
| juz list | Thirty rows with first surah and page, opened at the current juz. | الجزء ١٥ / الإسراء ١ / صفحة ٢٨٢ |
| field with a match | One best match replaces the lists and انتقال turns solid. All digit systems are accepted. | النبأ، صفحة ٥٨٢، الجزء ٣٠ / انتقال |
| number out of range | The sentence sits under the field. | أرقام الصفحات من ١ إلى ٦٠٤ |
| no such surah | Offers the full search with the same words. | لا سورة بهذا الاسم / بحث في القرآن |
| two flags close together | The second hangs one row lower; both poles stay on their pages. |  |
| no فاصل placed | The line has no flags and nothing replaces them. |  |

| Arabic | English |
|---|---|
| الفهرس | Index |
| رقم صفحة أو اسم سورة | Page number or surah name |
| انتقال | Go |
| السور | Surahs |
| الأجزاء | Juz |
| الحالية | Current |
| البقاء في صفحة ٢٩٤ | Stay on page 294 |
| أرقام الصفحات من ١ إلى ٦٠٤ | Page numbers run from 1 to 604 |
| لا سورة بهذا الاسم | No surah with this name |

#### العرض (Display sheet)

sheet. Phones: `reader-display`.

- **Purpose.** Set the paper, light and way of reading while seeing the page.
- **Main action.** None. Every change applies at once and the sheet closes with the X.
- **Entry.** العرض in the slot; عرض المصحف in الإعدادات; the paper row in المظهر.
- **Layout.** The sheet leaves the head and five whole lines of the page above it, without a scrim, so the page is the preview. تلقائي comes first; the six papers are real swatches with the real page on them.
- **Gestures.** Tap a paper or a choice. Drag the brightness ring: the sheet fades to the slider while dragging. Swipe down to close.
- **One hand.** The lower half holds the choices that change most; every row is a full-width target.
- **Accessibility.** Papers are one radio group of seven. Segments are radio groups. The switch row is the switch. Brightness speaks its percent and steps by five.
- **New data or logic.** The تلقائي paper value; people who chose a paper keep it.

| State | What happens | Copy |
|---|---|---|
| automatic paper | Follows the app theme. | ورق المصحف: تلقائي / كريمي مع الفاتح، ليلي مع الداكن، سيبيا مع الورقي |
| chosen paper | The swatch gets a thick ink ring and the row becomes its name. The app theme no longer changes it. | ورق المصحف: أخضر |
| long press choice | المعنى opens the tafsir together with the actions; الخيارات opens the actions only. | المعنى / الخيارات |
| landscape | The reading mode is fixed and says why. | الوضع الأفقي يعرض الصفحات بالتمرير دائمًا |
| opened from settings | The same sheet with a sample page above it. |  |

| Arabic | English |
|---|---|
| العرض | Display |
| ورق المصحف: تلقائي | Paper: automatic |
| كريمي، أبيض، سيبيا، أخضر، ليلي، ليلي أزرق | Cream, White, Sepia, Green, Night, Blue night |
| السطوع | Brightness |
| طريقة القراءة | Reading mode |
| صفحة / تمرير | Page / Scroll |
| عند الضغط مطوّلًا على الآية | On a long press on an ayah |
| المعنى / الخيارات | Meaning / Options |
| إبقاء الشاشة مضيئة | Keep the screen on |

#### وضع فاصل (Marker sheet)

sheet. Phones: `reader-fasil`.

- **Purpose.** Put one of the three named places on this ayah, or remove one.
- **Main action.** The suggested marker only: وضع هنا, or نقل إلى هنا.
- **Entry.** فاصل for the selected ayah; the فاصل icon in the head for this page; a flag in the margin.
- **Layout.** The title names the ayah and the ayah stays visible above the sheet. Three fixed rows: flag with its name, where it is, what can be done.
- **Gestures.** One tap writes, closes the sheet and leaves the undo in the slot.
- **One hand.** All actions are on the thumb side of the lower half.
- **Accessibility.** Each button speaks the full action with marker and ayah. Focus returns to the slot, where the undo is announced.
- **New data or logic.** Removing a marker, with undo. A new suggestion rule: a free marker comes before one that would have to move from far away. كل أماكني swaps the body of the same sheet.

| State | What happens | Copy |
|---|---|---|
| on this ayah | Says so and offers only removal. | على هذه الآية / إزالة |
| placed elsewhere | Its place and when it moved; go there or move it here. | نُقل أمس / انتقال / نقل إلى هنا |
| not placed | Suggested before any marker that is far away. | غير موضوع / بلا موضع في المصحف / وضع هنا |
| suggestion, all placed | The nearest marker before this ayah, else the one that moved last. | نقل إلى هنا |
| all three on this ayah | No solid button. |  |
| for a page | Opened from the head: the marker goes to the first ayah of the page. | وضع فاصل في صفحة ٢٩٤ |
| browse | Opened from a flag with no ayah selected: go or remove only. | الفواصل |
| renamed | The given name shows on the flag and is cut with an ellipsis after 12 letters. |  |
| places not loaded | Actions are disabled, so a place is never written twice. | تعذّر تحميل الفواصل / إعادة المحاولة |

| Arabic | English |
|---|---|
| وضع فاصل عند الكهف ١٠ | Place a marker at al-Kahf 10 |
| على هذه الآية | On this ayah |
| غير موضوع | Not placed |
| بلا موضع في المصحف | No place in the mushaf |
| وضع هنا | Place here |
| نقل إلى هنا | Move here |
| انتقال | Go |
| إزالة | Remove |
| كل أماكني | All my places |
| أُزيل فاصل الورد من الآية ١٠ من سورة الكهف | The Wird marker was removed from ayah 10 of al-Kahf |

#### أماكني (Places, inside the reader)

sheet. Phones: none drawn.

- **Purpose.** Jump to a فاصل or a saved ayah without leaving the page.
- **Main action.** A row: the sheet closes and the page opens there.
- **Entry.** أماكني in the slot, or كل أماكني in the فاصل sheet.
- **Layout.** The content of the أماكني tab in one sheet: the three فواصل, then the saved ayat.
- **Gestures.** A tap jumps, then «العودة إلى صفحة ٢٩٤» takes the slot. المزيد and تسمية swap the lower part of the same sheet. Drag down or the X closes it.
- **One hand.** The sheet covers the lower 70% of the screen, so the first rows sit under the thumb.
- **Accessibility.** A modal sheet with a heading. The page behind it is not reachable while it is open.

| State | What happens | Copy |
|---|---|---|
| after a removal | Undo stands inside the sheet for 8 seconds. | أُزيلت الآية ١٠ من أماكني / تراجع |
| nothing saved | The three فواصل stay; the saved part says how to save. | لا آيات محفوظة بعد |
| load failed | The same words as on the tab, with retry. | إعادة المحاولة |

| Arabic | English |
|---|---|
| أماكني | My places |

### المصحف (Mushaf tab, places and sharing)

The index, the three ribbons, the saved ayat with their words, and sharing an ayah as an image, a video or text.

#### المصحف (Mushaf tab: surahs and juz)

tab. Phones: `library-surahs`, `library-surahs-playing`, `library-ajza`, `library-ajza-full`, `library-large`.

- **Purpose.** Return to the page where reading stopped, or open any surah, juz, hizb or quarter.
- **Main action.** متابعة القراءة
- **Entry.** Second tab of the bottom bar. Re-tapping it scrolls to the top.
- **Layout.** Title, then three fixed tabs, so the tabs never move. In السور the surah where reading stopped is the big name, with its real mushaf lines and one solid button. The list below opens at the current surah. When the list is scrolled by hand, this block folds to one 64px row. The page number is part of the row text, so play is the only control beside the name.
- **Gestures.** Tap a surah: open its first page. Tap play: recite the whole surah and dock the mini player. Tap a juz: open its first page. The arrow opens its two hizb and eight quarters; one juz is open at a time. Swipe sideways between tabs.
- **One hand.** The continue button and the list sit in the lower two thirds. Play is at the row end, 48px wide.
- **Accessibility.** Tabs use role=tab. The row and its play or arrow button are two named targets. The arrow states expanded or collapsed. The ayah image reads as its reference, and as its text once the bundled text is attached.
- **New data or logic.** The 240 quarter starts already exist in the app but are never shown; opening at a quarter needs a jump to its ayah. First words of a quarter come from the bundled text. Opening from this list should count as a jump, so a brief look does not overwrite the last read place.

| State | What happens | Copy |
|---|---|---|
| default | The list opens at the surah of the last read page, on a quiet band. | موضع القراءة، الآية ١٠ من ١١٠ |
| playing | The recited surah carries the only red dot, the mini player docks and the continue button turns tonal. | تُتلى الآن، الآية ١٠ |
| juz open | The current juz is open. Each hizb has its start and three quarters with surah, ayah and page. First words show where the bundled text supplies them. | الحزب ٣٠، ربع الحزب، نصف الحزب، ثلاثة أرباع الحزب |
| first run | No last read: the big name is الفاتحة and the button starts reading. | بدء القراءة |
| loading | Skeleton rows in the real row height; the tabs work. |  |
| load failed | The surah list could not be read. A retry replaces the endless skeleton of today; the continue block still opens the page. | تعذّر عرض السور. إعادة المحاولة |
| offline | Nothing changes for reading. Play works for downloaded surahs; for others the mini player states the real cause. |  |
| large text | At 1.7 the big name loses its kashida, the button takes its own line and rows grow. Nothing is cut. |  |
| search | The search icon opens the one search page. A page number, juz or surah:ayah is answered there, which replaces the old list of 604 bare page numbers. |  |

| Arabic | English |
|---|---|
| المصحف | Mushaf |
| السور | Surahs |
| الأجزاء | Juz |
| أماكني | My places |
| متابعة القراءة | Continue reading |
| بدء القراءة | Start reading |
| موضع القراءة، الآية ١٠ من ١١٠ | Reading place, ayah 10 of 110 |
| تُتلى الآن، الآية ١٠ | Being recited, ayah 10 |
| ربع الحزب | Quarter of the hizb |
| نصف الحزب | Half of the hizb |
| ثلاثة أرباع الحزب | Three quarters of it |

#### أماكني (My places)

tab. Phones: `library-places`, `library-places-empty`, `library-places-failed`, `library-fasil-menu`, `library-rename`.

- **Purpose.** Find the three فواصل, the saved ayat and the last read page.
- **Main action.** متابعة القراءة
- **Entry.** Third tab of المصحف. The same content opens as a sheet from the reader.
- **Layout.** Continue first, then the three فواصل as flags fixed to the page edge, always in the same order, then saved ayat, newest first, with their text and page. Long ayat show up to a pause mark, never cut inside a phrase.
- **Gestures.** Tap a row: open the page with that ayah selected. The three dots open a menu beside the row. For a saved ayah it holds مشاركة and إزالة.
- **One hand.** The menu opens under the thumb, at the row end.
- **Accessibility.** A row reads as flag name, place and page. The menu button is named for its fasil or ayah. The menu takes focus and returns it on close. Undo stays until dismissed when a screen reader is on. In rename the keyboard's done key applies.
- **New data or logic.** Removing a placed fasil and renaming an unplaced one. A failed state in the places cubits. Ayah text and page on saved rows, from bundled data. Saved hadith move to the الحديث tab.

| State | What happens | Copy |
|---|---|---|
| filled | Two placed فواصل, one unplaced, three saved ayat. | نُقل اليوم عند ٥:٤٠ ص |
| fasil unplaced | Says how to place it. Its menu holds only تسمية. | غير موضوع. ضغطة مطوّلة على آية، ثم «فاصل» |
| empty, first run | Reading starts at الفاتحة. One example shows a long press on an ayah and the two choices that follow. | ثلاثة فواصل، لم يوضع أي منها بعد. لا آيات محفوظة بعد. |
| loading | Skeleton rows; writes wait. |  |
| load failed | Never drawn as empty. It says that nothing was deleted and what is paused. | لم يُحذف منها شيء، وهي باقية على الهاتف. |
| fasil menu | Go, rename, remove, on a surface with an ink edge. | انتقال، تسمية، إزالة |
| fasil removed | Applies at once, with undo in the snackbar. | أُزيل فاصل الورد من الآية ١٠ من سورة الكهف. تراجع |
| saved ayah removed | Applies at once, with undo that restores its date and order. | أُزيلت الآية ١٠ من سورة الكهف من الآيات المحفوظة. تراجع |
| rename | Dialog above the keyboard. It waits for تطبيق; an empty name restores the original. | الاسم الفارغ يعيد الاسم الأصلي «الورد». |
| write failed | The old place stays. | تعذّر الحفظ، وبقي الموضع السابق كما هو. |
| migrated entry | Saved ayat from old versions have no known date, so no date is shown. |  |
| offline | Everything here works. |  |

| Arabic | English |
|---|---|
| الفواصل | Markers |
| الآيات المحفوظة | Saved ayat |
| غير موضوع | Not placed |
| ضغطة مطوّلة على آية، ثم «فاصل» | Long press an ayah, then Marker |
| لا آيات محفوظة بعد. | No saved ayat yet. |
| علامة باسمها، تُنقل مع القراءة | A named mark that moves with the reading |
| تُضاف إلى الآيات المحفوظة | Added to the saved ayat |
| تعذّر عرض الفواصل والآيات المحفوظة | The markers and saved ayat could not be shown |
| إعادة المحاولة | Try again |
| انتقال | Go |
| تسمية | Rename |
| إزالة | Remove |
| تسمية فاصل الورد | Rename the Wird marker |
| تطبيق | Apply |
| إلغاء | Cancel |

#### تنزيل التلاوات (Recitation downloads)

route. Phones: `library-download`, `library-delete`.

- **Purpose.** Keep a surah for listening without internet, for the chosen reciter.
- **Main action.** تنزيل، على كل سورة
- **Entry.** The download icon in the المصحف bar.
- **Layout.** The reciter comes first because every row state belongs to that voice. One list, opened at the current surah, one written control per row. Download states stay out of the surah list, where they would compete with reading.
- **Gestures.** Tap the reciter to change it. Tap the word at the row end to download, cancel, delete or retry.
- **One hand.** Every control is at the row end, 48px high.
- **Accessibility.** Each control is named with its surah. Progress is announced at start, at the end and on failure, not at each percent.
- **New data or logic.** Failure type on the download state, the count of downloaded surahs per reciter, and choosing a reciter before anything plays.

| State | What happens | Copy |
|---|---|---|
| not downloaded | Shows the ayah count. | تنزيل |
| downloading | Percent of ayat with an ink line. Cancel is immediate and finished files are kept. | جارٍ التنزيل، ٤٠٪. إلغاء |
| downloaded | Says what it gives. Delete asks first. | منزّلة، تُسمع دون اتصال. حذف |
| failed | The cause comes from the real failure type. Retry fetches only the missing ayat. | تعذّر لعدم الاتصال بالإنترنت. إعادة المحاولة |
| reciter changed | All rows switch to the state of the new voice. |  |
| app closed | Downloads stop with the app; the page says so before it happens. | يستمر التنزيل ما دام التطبيق مفتوحًا، وما اكتمل منه يبقى. |
| delete dialog | Names the surah and the voice, and what still works. | حذف تنزيل سورة الإسراء؟ |
| failed elsewhere | A snackbar names the surah when the failure happens on another screen. | تعذّر تنزيل سورة مريم. إعادة المحاولة |

| Arabic | English |
|---|---|
| تنزيل التلاوات | Recitation downloads |
| تنزيل | Download |
| إلغاء | Cancel |
| حذف | Delete |
| إعادة المحاولة | Try again |
| حذف تنزيل سورة الإسراء؟ | Delete the download of Al-Isra? |
| تُحذف تلاوة مشاري راشد العفاسي من الهاتف. الاستماع إليها بعد ذلك يحتاج إلى الإنترنت. | The recitation by Mishary Rashid Alafasy is deleted from the phone. Listening to it afterwards needs the internet. |
| حذف التنزيل | Delete the download |

#### مشاركة الآية (Share an ayah)

sheet. Phones: `share-image`, `share-clip`, `share-limit`, `share-preparing`, `share-preparing-close`, `share-failed`.

- **Purpose.** Send one ayah as an image or text, or up to 10 ayat as a video.
- **Main action.** مشاركة الصورة / مشاركة الفيديو / مشاركة النص
- **Entry.** مشاركة in the ayah actions of the reader, or in the menu of a saved ayah.
- **Layout.** Format, then the real output, then its options, then one button. For a video the 9:16 frame stands beside its range, so the range, the time and the picture are read together. The time line is 60 seconds long with a tooth at the end of each ayah.
- **Gestures.** Tap a format, paper or switch: the preview changes at once. Plus and minus add or remove the last ayah. Drag down or X closes.
- **One hand.** All choices sit above the button, in the lower half. When content is taller than the sheet, options scroll and the button stays.
- **Accessibility.** Formats and papers are radio groups with a spoken choice. The preview reads as the ayah reference. Plus and minus name the ayah they add or remove, and the reason for a disabled plus is announced. Progress is announced at start and end.
- **New data or logic.** The logo on images and videos is a proposal for the owner. The basmala above a single ayah is left out of this image; today's output has it. The length of the next ayah must be measured ahead. Changing the reciter inside the sheet (it swaps the lower part in place) is new. The close question and the failure cause are new. All ayah lengths drawn are samples.

| State | What happens | Copy |
|---|---|---|
| image | One ayah in the mushaf's own lines, with the surah name and the small logo as a proposal. A very tall image is scaled to 4096px. | مشاركة الصورة |
| text | The exact message is the preview. Tafsir and paper are not shown, because they do not apply. | نص. مشاركة النص |
| opening | Skeleton preview. النص already works; the button waits. |  |
| card failed | The preview area says so with a retry. النص still works. | تعذّر تجهيز الصورة. إعادة المحاولة |
| tafsir loading | The card stays and can be shared without it. Turning the switch off cancels. | جارٍ تحميل التفسير |
| tafsir failed | The switch returns to off and the line gives the cause and a retry. If one added ayah has no tafsir, the line names that ayah. | تعذّر تحميل التفسير لعدم الاتصال بالإنترنت |
| tafsir does not fit | The switch turns off and the line says why. In a video the text ends at a whole sentence. | لا يتسع الإطار للتفسير مع هذه الآية |
| video | 1 to 10 consecutive ayat of one surah. The preview is the first frame. The basmala counts toward the time when the range starts at ayah 1. | من الآية ١٠ إلى الآية ١٢. ٢٩ ثانية |
| measuring | Plus waits while the next ayah is fetched; the range already chosen stays. | جارٍ حساب مدة الآية ١٣ |
| 60 second limit | Plus is off and the reason stands beside it before any tap. | الآية ١٥ مدتها ١٤ ثانية، وبها تتجاوز المدة ٦٠ ثانية. |
| 10 ayat or end of surah | Plus is off, with its own reason. | الحد ١٠ آيات / الآية ١١٠ آخر السورة |
| one ayah over 60 seconds | Allowed, with a plain notice. | قد تقصّ بعض التطبيقات الفيديو الأطول من ٦٠ ثانية. |
| audio failed | At the start: the format returns to image with a message. When adding: the chosen range stays. | تعذّر تحميل التلاوة |
| preparing | Options give way to one progress line. The screen stays awake and the system sheet opens by itself at the end. | جارٍ تجهيز الفيديو |
| closing while preparing | X, drag and back ask in the same sheet. Preparing goes on until an answer is given. | إيقاف تجهيز الفيديو؟ |
| cancelled | Back to the options, unchanged, without a message. |  |
| preparing failed | The cause when it is known, choices kept, retry in the place of share. Image and text remain in the formats above. The paper row is reached by scrolling. | تعذّر تجهيز الفيديو |
| system sheet did not open | Snackbar over the sheet. | تعذّر فتح نافذة المشاركة |
| offline | Image and text work. Video works when the ayat are downloaded or cached for the reciter. |  |

| Arabic | English |
|---|---|
| مشاركة الآية | Share the ayah |
| صورة | Image |
| فيديو | Video |
| نص | Text |
| التفسير الميسر | Al-Tafsir al-Muyassar |
| يُضاف نصه كاملًا تحت الآية | Its full text is added under the ayah |
| يُضاف ما يتسع له الإطار | As much as the frame holds is added |
| الورق | Paper |
| الحد ٦٠ ثانية | Limit 60 |
| يبقى التطبيق مفتوحًا حتى يكتمل التجهيز، ثم تُفتح نافذة المشاركة. | The app stays open until this is ready, then the share window opens. |
| إلغاء التجهيز | Cancel preparing |
| إيقاف تجهيز الفيديو؟ | Stop preparing the video? |
| اكتمل ٤٠٪. إغلاق النافذة يوقف التجهيز، ولا يُحفظ ما اكتمل منه. | 40% is done. Closing stops the preparing, and the finished part is not kept. |
| متابعة التجهيز | Continue preparing |
| إيقاف التجهيز وإغلاق النافذة | Stop and close |
| توقّف التجهيز عند الخروج من التطبيق. الآيات والخيارات باقية كما هي. | Preparing stopped when the app was left. The ayat and options are unchanged. |

### المشغّل (Listening)

One player that follows to every tab. The ayah in its real lines, a line that counts ayat, and four settings that show their value.

#### المشغّل المصغّر (Mini player)

state. Phones: `player-mini`.

- **Purpose.** Keeps pause and the current ayah in reach outside the reader.
- **Main action.** Pause or continue.
- **Entry.** Appears on every tab and pushed page while a recitation exists.
- **Layout.** Docked above the bottom navigation. The ayah and reciter are at the start, the transport at the end, and the thick piece on its top edge is the place in the range.
- **Gestures.** Tap the text to open the full player. There is no swipe to dismiss, so audio never runs without a stop control.
- **One hand.** The whole row sits just above the navigation, under the thumb.
- **Accessibility.** The text is one button named «فتح المشغّل» with the surah, ayah and reciter. Text grows to 1.4 and keeps one line.
- **New data or logic.** A player outside the reader, opened from any tab.

| State | What happens | Copy |
|---|---|---|
| Playing | The surah row in the list also says the ayah being recited. | تُتلى الآن، الآية ١٠ |
| Paused | The circle shows play. | متابعة |
| Fetching | The second line names the ayah being fetched, and pause still works. | جارٍ تحميل الآية ١١ |
| Failed | The cause replaces the second line and retry takes the place of play. | تعذّر تشغيل الآية ١١ |
| Ended | The end of the range removes the player. Nothing else starts. |  |

| Arabic | English |
|---|---|
| الكهف، الآية ١٠ من ١١٠ | Al-Kahf, ayah 10 of 110 |
| تُتلى الآن، الآية ١٠ | Being recited now, ayah 10 |
| متابعة القراءة | Continue reading |

#### المشغّل (Full player)

sheet. Phones: `player-full`, `player-before`, `player-repeating`, `player-waiting`, `player-error`, `player-interrupted`, `player-dark`, `player-large`.

- **Purpose.** Hear a surah and control it with large, plainly worded controls.
- **Main action.** Pause or continue, and «بدء الاستماع» before playing.
- **Entry.** Tap any mini player, or «خيارات الاستماع» in the reader before anything plays.
- **Layout.** From the top: close and end, the surah name, the ayah and its page, two real mushaf lines, the surah as a line, one status line, the transport, then five rows with their values. Ayah lines, status and transport have fixed heights, so nothing moves from one ayah to the next. A longer ayah shows its first two whole lines, and the page link opens the rest.
- **Gestures.** Drag down or tap the arrow to return to the mini player. Previous and next always start playing. The three option rows swap the lower part in place, and القارئ pushes a page.
- **One hand.** Transport and options are in the lower half. Only close and end sit at the top.
- **Accessibility.** Focus order follows the layout. The ayah art carries its label, the status line is a live region, the failure is an alert, and rows read label then value. Reduced motion stops the ring.
- **New data or logic.** Options that can be set before playing. A waiting state between ayat. The failure type passed to the player. The cause of an interruption. The app knows its own adhan; a call needs a platform check. Repeat progress shown from the counts already tracked. Repeat resets when a recitation ends. Whole mushaf lines cropped from the cached page with other ayat dimmed.

| State | What happens | Copy |
|---|---|---|
| Before playing | All options can be set first. The transport is one wide solid button and there is no end button. | بدء الاستماع |
| Playing | The red dot marks the ayah on the surah line and the status line says how far the recitation goes. | حتى نهاية السورة |
| Whole page | The scope of a page recitation is named. | حتى نهاية الصفحة |
| Paused | The circle shows play and the dot turns to ink, because red is only for sound. | متابعة |
| First loading | The target ayah appears at once with the ink ring around the circle. Pause is honoured: the ayah is prepared and not started. | جارٍ تحميل الآية ١٠ |
| Waiting between ayat | Nothing sounds while the next ayah is fetched. The ring and the words say so. | جارٍ تحميل الآية ١١ |
| Slow connection | After ten seconds the status line changes. | الاتصال بطيء، والتحميل مستمر |
| Failed ayah | The cause takes the place of the ayah lines, retry takes the place of play, and the rest stays. | تعذّر تشغيل الآية ١١ / لا يوجد اتصال بالإنترنت. / الآيات المنزّلة تعمل دون اتصال. |
| Failed: server slow | The cause follows the failure type. | استغرق الخادم وقتًا طويلًا في الرد. |
| Failed: file missing | Same place, another cause. | لم يتم العثور على البيانات المطلوبة. |
| Failed: server error | Same place, another cause. | حدث خطأ في الخادم. |
| Failed: unknown | Same place, no invented cause. | حدث خطأ غير متوقع. |
| Next ayah failed early | The current ayah still sounds, so pause stays. The status line warns, and retry appears only when sound stops. | تعذّر تحميل الآية ١١ حتى الآن |
| Stopped by the adhan | The recitation stays stopped. One tap goes on from the same point. | توقّفت التلاوة لأذان العصر، والمتابعة من الموضع نفسه |
| Stopped by a call | Same layout. When the cause is not known, the text says another sound started. | توقّفت التلاوة لورود مكالمة، والمتابعة من الموضع نفسه / توقّفت التلاوة لبدء صوت آخر |
| Headphones removed | Pause, with no automatic return. | توقّفت التلاوة لفصل السمّاعة |
| Repeating | The line becomes the passage. Dots and words count the repetition, with the red dot there. Above five times only the words remain. | المرة ٣ من ٥ / المقطع: المرة ١ من ٣ |
| Pause to repeat | The silence is named, with no countdown. | مهلة للترديد |
| Sleep timer set | The stop time replaces the scope in the status line. | تتوقف التلاوة عند ١٢:٥٠ م، بعد اكتمال الآية |
| Basmala before ayah 1 | The status line names it. Next goes to ayah 2, and if its audio is missing, ayah 1 plays directly. | البسملة، ثم الآية ١ |
| Away from the page | The page link opens the reader at the recited ayah and following resumes. | صفحة ٢٩٤ |
| Not downloaded | The last row starts the download for the current reciter. | تنزيل السورة |
| Downloading | The percentage counts ayat. A tap cancels and keeps finished ayat. | جارٍ التنزيل ٤٠٪ / إلغاء التنزيل |
| Downloaded | A tap asks before deleting. | منزّلة للاستماع دون اتصال / حذف التنزيل |
| Download failed | A tap fetches only what is missing. | تعذّر تنزيل السورة / إعادة المحاولة |
| Dark | Same layout on dark ink. |  |
| Large text | Values move under their labels, the name loses its stretch, and the transport stays pinned while the rows scroll. |  |
| Landscape | Two columns: name, ayah and transport on one side, rows on the other. |  |

| Arabic | English |
|---|---|
| إنهاء التلاوة | End recitation |
| حتى نهاية السورة | To the end of the surah |
| بدء الاستماع | Start listening |
| من الآية ١٠ إلى نهاية السورة | From ayah 10 to the end of the surah |
| القارئ | Reciter |
| التكرار | Repeat |
| السرعة | Speed |
| مؤقّت النوم | Sleep timer |
| تنزيل السورة | Download the surah |
| مرة واحدة | Once |
| بلا مؤقّت | No timer |
| الآية ٥ مرات، المقطع ٣ مرات | Ayah 5 times, passage 3 times |
| جارٍ تحميل الآية ١١ | Fetching ayah 11 |
| تعذّر تشغيل الآية ١١ | Ayah 11 could not be played |
| لا يوجد اتصال بالإنترنت. | There is no internet connection. |
| الآيات المنزّلة تعمل دون اتصال. | Downloaded ayat work without a connection. |
| إعادة المحاولة | Try again |
| توقّفت التلاوة لأذان العصر، والمتابعة من الموضع نفسه | Recitation stopped for the Asr adhan and continues from the same point |

#### التكرار (Repeat and range)

state. Phones: `player-repeat`, `player-crossing`.

- **Purpose.** Choose a passage and how often each ayah and the passage repeat.
- **Main action.** «تطبيق».
- **Entry.** The التكرار row of the full player.
- **Layout.** It replaces everything below the ayah number in the same sheet. Ends come first as numbers and as a line with two handles, then the counts, which one is endless, the pause, the total and the button. Pause moves to the top corner while the transport is hidden.
- **Gestures.** Drag a handle, and at the edge the line scrolls through the surah. Tap a number to type it. Steppers change by one. Back leaves without applying.
- **One hand.** Counts, pause and apply are in the lower half. The ends can also be typed.
- **Accessibility.** Handles are sliders with ayah values. Number buttons say what they set. The endless choice and the pause are radio groups, and the total is announced when it changes.
- **New data or logic.** New: مهلة للترديد, a silent pause after each repetition. Changes to the range are held until apply. Total of recitations. Read-only range for passages across surahs already exists; its line needs the ayah count of both parts.

| State | What happens | Copy |
|---|---|---|
| Editing | Nothing changes in the recitation until apply. | تطبيق |
| Typing a number | The keypad opens in place and accepts Arabic and Western digits. An empty entry keeps the old number. | من الآية ١٠ |
| Ends crossed | An end below the start moves to the start. Numbers beyond the surah stop at its last ayah. |  |
| Whole surah | One text button returns both ends to the surah. | السورة كلها |
| Endless ayah | Only one count can be endless. Its stepper turns off and says so. | بلا توقف |
| Endless passage | The total becomes words. | ١١ آية، والمقطع يتكرر حتى إنهاء التلاوة |
| Range across surahs | The two ends are text, with a tall tooth where the second surah starts. Counts still work. | مقطع من سورتين: طرفاه ثابتان، ويمكن تغيير عدد المرات. |
| Applied | The start applies at its ayah, and the player returns with the new summary. | الآية ٥ مرات، المقطع ٣ مرات |
| whole page | Sets the two ends to the first and last ayah of the page. If the page crosses two surahs, the ends are read-only as in the state for that case. | الصفحة كلها |

| Arabic | English |
|---|---|
| التكرار | Repeat |
| التحديد على الصفحة | Choose on the page |
| من الآية | From ayah |
| إلى الآية | To ayah |
| السورة كلها | Whole surah |
| تكرار كل آية | Repeat each ayah |
| تكرار المقطع | Repeat the passage |
| بلا توقف | Endless |
| مهلة للترديد بعد كل مرة | Pause to repeat after each time |
| بلا مهلة | No pause |
| بقدر الآية | As long as the ayah |
| ٤ آيات، ٦٠ تلاوة في المجموع | 4 ayat, 60 recitations in total |
| تطبيق | Apply |
| الصفحة كلها | Whole page |

#### تحديد المقطع على الصفحة (Range on the page)

state. Phones: `player-range-page`.

- **Purpose.** Set the two ends by touching ayat on the mushaf page.
- **Main action.** «تطبيق».
- **Entry.** «التحديد على الصفحة» in التكرار.
- **Layout.** The page keeps its place and size. The passage is tinted with a grip at each end, and the reader slot holds cancel, the two ends, pause and apply.
- **Gestures.** Tap an ayah to move the nearest end. Drag a grip for the same result. Turning the page keeps the passage.
- **One hand.** Cancel, pause and apply are at the bottom edge.
- **Accessibility.** Each ayah is a button that says its number and whether it starts or ends the passage. The ends are announced after each tap. The numbers in التكرار do the same job without the page.
- **New data or logic.** A selection mode in the reader that edits the range.

| State | What happens | Copy |
|---|---|---|
| Choosing | The ayah being recited keeps its own tint and the red dot. | من الآية ١٠ إلى الآية ١٣ |
| One ayah | Both ends stand on the same ayah. | الآية ١٠ |
| Another surah touched | The end stops at the last ayah of the same surah and the slot says why. | المقطع داخل سورة واحدة |
| Cancelled | The earlier range stays. | إلغاء التحديد |

| Arabic | English |
|---|---|
| من الآية ١٠ إلى الآية ١٣ | From ayah 10 to ayah 13 |
| لمس آية ينقل أقرب طرف | Touching an ayah moves the nearest end |
| تطبيق | Apply |
| إلغاء التحديد | Cancel the choice |

#### مؤقّت النوم (Sleep timer)

state. Phones: `player-timer`.

- **Purpose.** Stop the recitation by itself at a known time.
- **Main action.** Pick a time. It applies at once.
- **Entry.** The مؤقّت النوم row of the full player.
- **Layout.** Only the rows below the transport change. Six choices with their units, and the stop time in the status line above the transport.
- **Gestures.** Tap a choice, then back returns to the rows.
- **One hand.** All six choices are in the lowest third.
- **Accessibility.** A radio group. The status line announces the stop time after a choice.
- **New data or logic.** New: the sleep timer, and stopping after the current ayah.

| State | What happens | Copy |
|---|---|---|
| None | The status line returns to the scope. | بلا مؤقّت |
| Minutes | The stop time is written and the ayah is finished first. | تتوقف التلاوة عند ١٢:٥٠ م، بعد اكتمال الآية |
| End of surah | No clock time, because it is not known. | تتوقف التلاوة عند نهاية السورة |
| Paused | The stop time stays as written. |  |
| Time reached | The recitation pauses after the ayah and its place stays. | توقّفت التلاوة لانتهاء المؤقّت |

| Arabic | English |
|---|---|
| بلا مؤقّت | No timer |
| ١٥ دقيقة | 15 minutes |
| ٣٠ دقيقة | 30 minutes |
| ٤٥ دقيقة | 45 minutes |
| ساعة واحدة | One hour |
| نهاية السورة | End of the surah |
| تتوقف التلاوة عند ١٢:٥٠ م، بعد اكتمال الآية | Recitation stops at 12:50 PM, after the ayah is complete |

#### السرعة (Speed)

state. Phones: `player-speed`.

- **Purpose.** Choose one of six speeds.
- **Main action.** Pick a speed. It applies at once.
- **Entry.** The السرعة row of the full player.
- **Layout.** Only the rows below the transport change. Six equal choices in two rows, slowest first.
- **Gestures.** Tap a choice, then back returns to the rows.
- **One hand.** All choices are in the lowest third.
- **Accessibility.** A radio group. Each choice is read as a speed, for example «السرعة ١٫٢٥».
- **New data or logic.** 

| State | What happens | Copy |
|---|---|---|
| Chosen | The sound changes at once and the choice stays for later recitations. | تبقى السرعة المختارة للتلاوات التالية. |
| Nothing playing | The choice is stored and used at the start. |  |

| Arabic | English |
|---|---|
| السرعة | Speed |
| تبقى السرعة المختارة للتلاوات التالية. | The chosen speed stays for later recitations. |

#### القارئ (Reciters)

route. Phones: `player-reciters`.

- **Purpose.** Choose one of 13 reciters and 17 recitations.
- **Main action.** Pick a voice. It applies at once.
- **Entry.** The القارئ row of the full player, the القارئ row in الإعدادات, and the reciter row on تنزيل التلاوات.
- **Layout.** The current reciter is first and large. Reciters with more than one style follow with their styles as buttons, then the rest. A line under a name says that this surah is downloaded in that voice.
- **Gestures.** Scroll. A tap chooses and stays on the page, back returns to the page it was opened from.
- **One hand.** Rows are 60 high across the full width, and the mini player stays at the bottom.
- **Accessibility.** One radio group. Style buttons are read with the full name of the reciter.
- **New data or logic.** Person and style as separate fields. Full names for المنشاوي and عبد الباسط. Download status of the surah for every voice.

| State | What happens | Copy |
|---|---|---|
| Playing or paused | A new voice restarts the current ayah from its beginning, and the page says so first. | عند اختيار قارئ آخر تُعاد الآية ١٠ من أولها بصوته. |
| Nothing playing | That line is absent. |  |
| Downloaded in a voice | The style is named when there are several. | سورة الكهف منزّلة، مرتَّل |
| Not downloaded | Said for the current reciter only. | سورة الكهف غير منزّلة بصوته |
| Offline | Voices that have this surah come first. | تعمل دون اتصال |

| Arabic | English |
|---|---|
| القارئ الحالي | Current reciter |
| ١٣ قارئًا، ١٧ تلاوة | 13 reciters, 17 recitations |
| أكثر من أسلوب | More than one style |
| أسلوب واحد | One style |
| مرتَّل | Murattal |
| مجوَّد | Mujawwad |
| معلِّم | Teaching |
| سورة الكهف منزّلة | Surah Al-Kahf is downloaded |

#### نوافذ التلاوة (Player dialogs and system controls)

dialog. Phones: none drawn.

- **Purpose.** Confirm what cannot be undone and mirror the player outside the app.
- **Main action.** Confirm or cancel.
- **Entry.** Deleting a download, or the system media controls.
- **Layout.** A short dialog with two buttons. The system draws its own controls from the title, reciter and artwork.
- **Gestures.** Tapping outside cancels.
- **One hand.** Buttons are at the bottom of the dialog.
- **Accessibility.** The dialog takes focus and returns it to the row.
- **New data or logic.** Artwork for the iOS media controls.

| State | What happens | Copy |
|---|---|---|
| Delete a download | The lower half of the player swaps to the question; no dialog opens over the sheet. | حذف تنزيل سورة الكهف؟ / حذف التنزيل / إلغاء |
| Download failed elsewhere in the app | A short message with retry. | تعذّر تنزيل سورة مريم / إعادة المحاولة |
| System controls | Previous, play or pause, next, stop and seek. A tap opens the reader at the ayah. | الكهف، الآية ١٠ |
| App swiped away | Recitation stops. |  |

| Arabic | English |
|---|---|
| حذف التنزيل | Delete the download |
| إلغاء | Cancel |

### الأذكار (Adhkar)

The set that is due now in one tap. Then a zone that can be counted on without looking.

#### الأذكار (Adhkar)

tab. Phones: `adhkar-hub`, `adhkar-hub-resume`, `adhkar-hub-quiet`, `adhkar-hub-nolocation`.

- **Purpose.** Start or continue the set whose time it is, and reach every other set and du'a.
- **Main action.** بدء الأذكار, or متابعة الأذكار when a set was left part way.
- **Entry.** Third tab of the bottom bar. The due rows on اليوم open their set directly, without this page.
- **Layout.** The due set is the one big name with its button, because it is the reason for most visits. The other sets follow as rows in the order of the day, with prayer and time under the name and the real count at the end. The ten occasions follow with their counts, then the note on sources.
- **Gestures.** Scroll. Tap a row to open it. Tapping the tab again scrolls to the top.
- **One hand.** The main button is in the middle of the screen and every row is full width.
- **Accessibility.** The big name is a heading. A row reads name, prayer and time, count, status. The red dot is hidden from the screen reader because the words say it.
- **New data or logic.** اختيار مدينة needs the bundled city list. Item counts per category are counted from the bundled file.

| State | What happens | Copy |
|---|---|---|
| After-prayer set due | For the first hour after each of the five prayers the after-prayer set takes the big name, with the red dot beside «وقتها الآن». | وقتها الآن، ١٠ أذكار / بدء الأذكار |
| Timed set due | Morning from Fajr to Dhuhr, evening from Asr to Isha, sleep from Isha to Fajr. After-prayer wins during its hour and the timed set stays as a row. | وقتها الآن، ١٣ ذكرًا |
| Set left part way | The due set shows the place it stopped at and the title of that dhikr. A set in progress that is not due shows the place at the end of its row. | وقتها الآن، الذكر ٧ من ١٢ / متابعة الأذكار / الذكر ٧ من ١٢ |
| Set finished | A tick and one word at the end of the row. A finished due set is no longer the big name. | تمّت |
| Nothing due | Between Dhuhr and Asr after the first hour, or when the due set is finished: no big name, no red dot, all six sets as rows. |  |
| No location or no prayer times | No times and nothing is marked as due. One line gives the cause, with two buttons. Every set opens as usual. | الموقع غير محدّد، فلا تظهر المواقيت. كل الأذكار متاحة. |
| Location known, times could not be loaded | The same list without times; the line names the real cause and offers a retry. | تعذّر تحميل المواقيت. كل الأذكار متاحة. / إعادة المحاولة |
| Loading | Skeleton rows in the shape of the list. The text file is in the app, so this is rarely seen. |  |
| The text file cannot be read | One message with a retry, on this page and on every adhkar page. | تعذّر فتح الأذكار. / إعادة المحاولة |
| Offline | Everything here works. |  |

| Arabic | English |
|---|---|
| الأذكار | Adhkar |
| وقتها الآن | Now |
| بدء الأذكار | Start the adhkar |
| متابعة الأذكار | Continue the adhkar |
| من الفجر، ٥:١٥ ص | From Fajr, 5:15 am |
| بعد كل صلاة | After every prayer |
| في أي وقت | Any time |
| تمّت | Done |
| أدعية لكل حال | Du'as for every occasion |
| الموقع غير محدّد، فلا تظهر المواقيت. كل الأذكار متاحة. | The location is not set, so times are not shown. All adhkar are available. |
| تحديد الموقع | Set location |
| اختيار مدينة | Choose a city |
| يضم هذا القسم ما أمكن توثيقه من كتب الحديث في التطبيق، وقد لا ترد فيه أذكار مشهورة. | This section holds what could be traced to the app's own hadith books, so some well-known adhkar may be missing. |

#### جلسة الأذكار (Counting session)

route. Phones: `adhkar-count`, `adhkar-hundred`, `adhkar-done`, `adhkar-long`, `adhkar-landscape`, `adhkar-large`.

- **Purpose.** Read each dhikr and count it, without needing to look at the screen.
- **Main action.** The counting zone.
- **Entry.** The hub, a due row on اليوم, or the offer of another set on an end page. Full screen, without the bottom bar.
- **Layout.** Text above, a 12px dead band, then the counting zone on the lower 45% of the screen. Undo, source and save sit above the dead band, so a missed touch neither removes a count nor opens a page. A one-time dhikr gets a short bar instead, so text, virtue and source fit. The bars under the title show the place in the set; the dots in the zone show only repetitions.
- **Gestures.** Tap anywhere in the zone to count; two thumbs work. Swipe the text to move to the next or previous dhikr without counting. Long text scrolls. A drag over 40px in the zone is not a count.
- **One hand.** The zone is under either thumb. Undo and save are just above it.
- **Accessibility.** The zone is one button named after the dhikr, with the count as its value; tap and increase both count one. Only the last repetition, a move and the end are spoken. Light vibration on each count, stronger at each ten and at the end. Reduced motion removes the page and count animation. The dhikr and zone text stop growing at 1.3 of the system size; the reader's own step multiplies it.
- **New data or logic.** Showing the next dhikr and the pause button in the session are new. The short bar changes the zone height by dhikr type; the present rule keeps one height.

| State | What happens | Copy |
|---|---|---|
| Before the first count | The number is written in words. | ثلاث مرات / العدّ باللمس |
| Counting | The large number, the total, and a dot for each repetition with the red dot on the latest one. | ١٢ من ٣٣ |
| Counting to 100 | Ten bars for the tens and ten dots for the current ten. | ٤٦ من ١٠٠ |
| Three or seven times | The same marks, drawn larger; the red dot stays at 16px inside its ring. | ٢ من ٣ |
| Thirty-four times | Two rows of seventeen dots. |  |
| One time | A short bar with a ring that fills on touch. | مرة واحدة / لمسة بعد القراءة |
| Count complete | The zone turns to ink with no red, names the next dhikr and ignores touches: 0.4 s before another repeated dhikr, otherwise until 0.7 s (repeated) or 0.35 s (one-time) pass without a touch. | تمّ / التالي: التحميد دبر الصلاة، ٣٣ مرة |
| Automatic move off, or a screen reader on | The zone stays in ink and the next touch moves on. | لمسة للانتقال |
| Undo | Takes one repetition off. At zero, after an automatic move, it goes back one step to the previous dhikr. Otherwise it is disabled at zero. | تراجع |
| Return to a set | Opens at the saved dhikr and count. Progress lasts 12 hours after the last touch; an unfinished after-prayer set lasts one hour. |  |
| Progress expired while open | The next touch counts nothing and the set returns to its first dhikr. |  |
| Longer text than the screen | The text area scrolls and always ends on a whole line. The zone keeps its size for the whole session, except the short bar. |  |
| Quran in a set | Whole surahs and verses use the mushaf page art, with leading narration words dimmed when the item has them. |  |
| Dhikr with a note | The note follows the text and virtue as plain text. |  |
| Large text | The set name wraps, the source moves under the dhikr, and the zone keeps its height. |  |
| Landscape or short window | Text on one side and the zone on the other, both usable at once. |  |
| Recitation playing | A pause button stays in the top bar beside the list; the rest of the player is hidden. | إيقاف مؤقت |
| Saved | The heart fills and the word changes. | محفوظ |
| Screen awake | The screen stays on while counting and is released after 5 idle minutes. |  |
| virtue with its own source | When the virtue comes from another hadith than the dhikr, its label names that source. This is so for 6 dhikr. | الفضل، سنن أبي داود ٥٠٨٨ |

| Arabic | English |
|---|---|
| الذكر ٥ من ١٠ | Dhikr 5 of 10 |
| العدّ باللمس | Tap to count |
| مرة واحدة | Once |
| لمسة بعد القراءة | Tap after reading |
| لمسة للانتقال | Tap to move on |
| تمّ | Complete |
| التالي: التحميد دبر الصلاة، ٣٣ مرة | Next: Alhamdulillah after prayer, 33 times |
| تراجع | Undo |
| التراجع عن آخر عدّ | Undo the last count (spoken name) |
| حفظ | Save |
| محفوظ | Saved |
| الفضل | Virtue |
| قائمة الأذكار | List of adhkar |
| خيارات القراءة | Reading options |

#### نهاية الأذكار (End of the set)

state. Phones: `adhkar-end`, `adhkar-end-partial`.

- **Purpose.** Say truthfully whether the set is complete and offer the next step.
- **Main action.** العودة إلى الأذكار when complete, متابعة ما بقي when not.
- **Entry.** The last page of a session, by the automatic move or a swipe.
- **Layout.** The set's big name with one line of status under it. The buttons start where the counting zone was, so the thumb stays in place. When counts are left, those dhikr are listed with their counts between the status and the buttons.
- **Gestures.** Swipe back to the last dhikr. Tap a row that is left to go to it.
- **One hand.** Both buttons are in the lower half.
- **Accessibility.** Focus moves to the set name and the status is spoken once.
- **New data or logic.** The list of what is left and the line about the next time are new views of saved progress and prayer times.

| State | What happens | Copy |
|---|---|---|
| Everything counted | All bars are filled. | تمّ بحمد الله |
| Read without counting at all | Also treated as complete. | تمّ بحمد الله |
| Some left | Empty bars mark what is left, and the rows name it. | بقي ذكران لم يكتمل عدّهما / متابعة ما بقي |
| One left, or three and more | The same line with the right number. | بقي ذكر لم يكتمل عدّه / بقيت ٣ أذكار لم يكتمل عدّها |
| After-prayer set, times known | Names the next prayer after which its time comes. | يحين وقتها التالي بعد صلاة العصر، ٢:٤٣ م. |
| Another set, or times unknown | No line about the next time. |  |
| Another set is due and unfinished | The solid button opens it; the return becomes text. | بدء أذكار المساء |
| Just arrived | The buttons ignore touches for 0.7 s, so a counting thumb cannot press them. |  |
| Start again | Asks in place before clearing. | سيُمسح العدّ في هذه الأذكار. / البدء من جديد / إلغاء |

| Arabic | English |
|---|---|
| تمّ بحمد الله | Completed, praise be to Allah |
| يحين وقتها التالي بعد صلاة العصر، ٢:٤٣ م. | Its next time is after the Asr prayer, 2:43 pm. |
| العودة إلى الأذكار | Back to adhkar |
| البدء من جديد | Start again |
| بقي ذكران لم يكتمل عدّهما | Two dhikr are not fully counted |
| متابعة ما بقي | Finish the rest |

#### قائمة الأذكار (List of the set)

sheet. Phones: `adhkar-list`.

- **Purpose.** See the whole set and go to any dhikr.
- **Main action.** A row.
- **Entry.** The list button in the session and on the end page.
- **Layout.** One row per dhikr: its number, or a tick when complete, then its name and how many times. The current one is shaded and shows its count.
- **Gestures.** Tap a row to go there. Drag down or press the X to close.
- **One hand.** The rows are in the lower three quarters of the screen.
- **Accessibility.** Each row reads name, then complete or the count. The current row is announced as current.

| State | What happens | Copy |
|---|---|---|
| Complete | A tick takes the place of the number. | تمّ |
| Current or partly counted | The count replaces the number of times. | ١٢ من ٣٣ |
| Not started | How many times. | ٣٣ مرة |
| Longer set | Opens scrolled to the current dhikr. |  |

| Arabic | English |
|---|---|
| قائمة الأذكار | List of adhkar |
| مرة واحدة | Once |
| ٣ مرات | 3 times |
| ٣٣ مرة | 33 times |

#### خيارات القراءة (Reading options)

sheet. Phones: `adhkar-options`.

- **Purpose.** Change text size, automatic move and vibration, or start the set again.
- **Main action.** None: every change applies at once.
- **Entry.** The options button in the session and on a du'a page.
- **Layout.** A live sample of the current dhikr above five sizes, then two switches, then start again last because it clears counts.
- **Gestures.** Tap a size. The whole row toggles its switch.
- **One hand.** The sheet stays in the lower half.
- **Accessibility.** The sizes are one radio group with names such as «الحجم ٢ من ٥». The switches are the whole row.
- **New data or logic.** الاهتزاز needs a new stored setting; vibration is always on today. Opening these options from a du'a page is also new.

| State | What happens | Copy |
|---|---|---|
| Text size | Five steps: 0.85, 1, 1.2, 1.4 and 1.6. The second is the default. | حجم خط الذكر |
| Automatic move | On by default. | الانتقال التلقائي / إلى الذكر التالي بعد اكتمال العدّ |
| Vibration, new | On by default. It appears only on phones that can vibrate. | الاهتزاز / خفيف مع كل عدّ، وأقوى عند الاكتمال |
| Start again, something counted | The row changes in place to a question with two answers; no dialog opens over the sheet. | سيُمسح العدّ في هذه الأذكار. / البدء من جديد / إلغاء |
| Start again, nothing counted | The row is not shown. |  |
| Opened from a du'a page | Only the text size is shown. |  |

| Arabic | English |
|---|---|
| خيارات القراءة | Reading options |
| حجم خط الذكر | Text size |
| الانتقال التلقائي | Move on by itself |
| إلى الذكر التالي بعد اكتمال العدّ | To the next dhikr once the count is complete |
| الاهتزاز | Vibration |
| خفيف مع كل عدّ، وأقوى عند الاكتمال | Light on each count, stronger when complete |
| البدء من جديد | Start again |
| يمسح العدّ في هذه الأذكار | Clears the counts in this set |

#### المصدر (Source)

sheet. Phones: `adhkar-source`.

- **Purpose.** Show where the words and the virtue come from, and open the full hadith or the ayah.
- **Main action.** A reference row.
- **Entry.** The source link in the session and the source row on a du'a page.
- **Layout.** One row per distinct reference: its role, then book and number. Copy and share follow. No grade is shown because the data has none.
- **Gestures.** Tap a row to open the hadith page or the mushaf at the ayah; back returns to this sheet.
- **One hand.** All rows and buttons are in the lower half.
- **Accessibility.** Each row reads role, book and number as one button.

| State | What happens | Copy |
|---|---|---|
| Hadith | The hadith that establishes the practice. | الحديث، جامع الترمذي ٣٣٨٨ |
| Wording from another hadith | A second row, on 7 items. | نص الذكر، صحيح البخاري ٨٤٣ |
| Virtue from another hadith | A second row, on 6 items. | الفضل، سنن أبي داود ٥٠٨٨ |
| Verse | Opens the mushaf at that ayah and works offline. | الآية، سورة البقرة، الآية ٢٥٥ |
| Opening a hadith | Progress shows in ink inside the row. |  |
| No connection | The error stands under its row; another tap retries. The reference stays readable. | تعذّر فتح الحديث لعدم الاتصال بالإنترنت. |
| Slow server or server error | The real cause under the row. | استغرق الخادم وقتًا طويلًا في الرد. / حدث خطأ في الخادم. |
| Hadith not found |  | نص هذا الحديث غير متاح الآن. |
| Copied | The button's word changes until the sheet closes. | تم النسخ |
| Share did not open | A short message at the bottom. | تعذّر فتح نافذة المشاركة |

| Arabic | English |
|---|---|
| المصدر | Source |
| الحديث | Hadith |
| نص الذكر | Wording |
| الفضل | Virtue |
| الآية | Verse |
| قراءة الحديث كاملًا تحتاج إلى اتصال بالإنترنت، إلا في الكتب المنزّلة. | Reading the full hadith needs an internet connection, except in downloaded books. |
| نسخ الذكر | Copy the dhikr |
| مشاركة | Share |

#### أدعية الحال (Occasion)

route. Phones: `adhkar-occasion`.

- **Purpose.** Find the right du'a for a situation.
- **Main action.** A row.
- **Entry.** A row under أدعية لكل حال on the hub.
- **Layout.** The occasion is the page title with its number of du'as. Each row has the title, the first words cut at the end of a phrase, and the number of times when it is above one.
- **Gestures.** Scroll, tap a row.
- **One hand.** Rows are full width.
- **Accessibility.** Each row reads title, first words, number of times.
- **New data or logic.** First words need a cut position for long texts, so that no phrase or name is broken.

| State | What happens | Copy |
|---|---|---|
| List | Between 2 and 21 du'as. |  |
| Item from the Quran | The surah and ayat are named; the ayah itself is shown on its page. | سورة الفاتحة، ٧ آيات |
| Loading or unreadable file | The same as on the hub. | تعذّر فتح الأذكار. / إعادة المحاولة |

| Arabic | English |
|---|---|
| المرض وعيادة المريض | Illness and visiting the sick |
| ٨ أدعية | 8 du'as |
| ٧ مرات | 7 times |

#### الدعاء (Du'a)

route. Phones: `adhkar-read`.

- **Purpose.** Read one du'a with its guidance and source.
- **Main action.** The text itself.
- **Entry.** A row in an occasion, in الأذكار المحفوظة or in search. It steps through exactly that list.
- **Layout.** Title, words, then how many times in words, the note and the source, so the guidance is read after the text. The labelled actions and two wide buttons stay at the bottom; the buttons carry the number they lead to. A reading page: its dock takes the place of the tabs.
- **Gestures.** Swipe for the next or previous du'a. Long text scrolls and ends on a whole line.
- **One hand.** Actions and both buttons are just above the bottom bar.
- **Accessibility.** Order: position, title, text, times, note, source, actions, previous, next. The buttons remove the need to swipe.
- **New data or logic.** The previous and next buttons, the options button and the link from a dhikr to its set are new.

| State | What happens | Copy |
|---|---|---|
| Once | The line with the number of times is left out. |  |
| Several times | Written in words. It is not counted here. | ٧ مرات |
| Virtue | A labelled quotation under the text. | الفضل |
| Note | Plain text under the number of times. |  |
| Quran du'a | The mushaf lines of the ayah, with narration words before the du'a dimmed. |  |
| First or last item | The button that leads nowhere is disabled. |  |
| Saved | The heart fills. | محفوظ |
| Copied | The word stays until another du'a opens. | تم النسخ |
| A dhikr from a counted set | Reached from saved items or search: a button opens its set at this dhikr. | العدّ في أذكار الصباح |
| Share did not open | A short message at the bottom. | تعذّر فتح نافذة المشاركة |

| Arabic | English |
|---|---|
| الدعاء ٢ من ٨ | Du'a 2 of 8 |
| ٧ مرات | Seven times |
| المصدر | Source |
| حفظ | Save |
| نسخ | Copy |
| مشاركة | Share |
| السابق، ١ | Previous, 1 |
| التالي، ٣ | Next, 3 |

#### الأذكار المحفوظة (Saved adhkar)

route. Phones: `adhkar-saved-empty`.

- **Purpose.** Return to a kept dhikr or du'a.
- **Main action.** A row.
- **Entry.** The heart on the hub.
- **Layout.** The same rows as an occasion, newest first, with the set or occasion named under each. The empty page explains the save button.
- **Gestures.** Tap a row to read it.
- **One hand.** The one button is in the middle of the screen.
- **Accessibility.** The heart icon is decorative; the text says what to do.
- **New data or logic.** Removing from the list with undo is new.

| State | What happens | Copy |
|---|---|---|
| Empty |  | لا أذكار محفوظة بعد |
| List | The category name tells apart two items with the same title. | أذكار المساء |
| Removed | The row leaves the list and can be brought back. | أُزيل الذكر من الأذكار المحفوظة / تراجع |
| An item no longer in the file | Hidden, but kept in storage. |  |

| Arabic | English |
|---|---|
| الأذكار المحفوظة | Saved adhkar |
| لا أذكار محفوظة بعد | No saved adhkar |
| زر «حفظ» بجانب كل ذكر ودعاء يضيفه إلى هذه القائمة، والأحدث أولًا. | The Save button beside each dhikr and du'a adds it to this list, newest first. |
| العودة إلى الأذكار | Back to adhkar |

#### بحث في الأذكار (Search in adhkar)

route. Phones: none drawn.

- **Purpose.** Find a dhikr by its words or its title.
- **Main action.** A result.
- **Entry.** The search button on the hub and on an occasion.
- **Layout.** The app-wide search, opened with the الأذكار group first.
- **Gestures.** Type; tap a result to read it.
- **One hand.** The field opens the keyboard at once.
- **Accessibility.** The number of results is spoken after typing stops.
- **New data or logic.** Adhkar search is separate today; the shared search is new.

| State | What happens | Copy |
|---|---|---|
| Before typing | Recent searches, or examples when there are none. | عمليات البحث الأخيرة |
| Results | Title, first words and category. Vowels and hamza forms are ignored. |  |
| No results |  | لا نتائج لهذا البحث |

| Arabic | English |
|---|---|
| بحث | Search |
| لا نتائج لهذا البحث | No results for this search |

### الحديث (Hadith)

A book opens on its contents and is read like a book: numbered text that runs on, not a list of cut-off chains of narrators.

#### الحديث (Hadith books)

tab. Phones: `hadith-books`.

- **Purpose.** Open one of the seven books, or return to the hadith where reading stopped.
- **Main action.** متابعة القراءة
- **Entry.** Fourth tab.
- **Layout.** Seven names of equal weight fill the page with their real counts. The last place is docked above the tabs with two lines of its own quoted words, so it is recognised by its text. A download is only a word after the count.
- **Gestures.** Tap a row to open its contents. Tapping the tab again scrolls to the top.
- **One hand.** The solid button and the lower books are in the thumb zone.
- **Accessibility.** Each row is one target read as name, count and download state. The list is bundled, so it has no loading or error state.
- **New data or logic.** Last place per book. Counts must come from the bundled index: five of the seven shown today are wrong. The visible failed state of a download: it exists in code but nothing shows it.

| State | What happens | Copy |
|---|---|---|
| default | Bukhari is the last book read. | متابعة القراءة |
| no last place | The dock is absent and the seven rows take its space. |  |
| last place not cached | The dock keeps the book, kitab and number and drops the two lines. | صحيح البخاري، كتاب الإيمان، الحديث ١٠ |
| downloading | The count is replaced by the percent, in words only. | جارٍ التنزيل، ٤٠٪ |
| download starting | Shown from the tap until the first percent arrives. | يبدأ التنزيل |
| download failed | The row says so and opens the book, where retry waits. | لم يكتمل التنزيل |
| downloaded | One word after the count. | ٧٥٦٤ حديثًا في ٥٦ كتابًا، منزّل |
| large text | The two quoted lines drop first, then the page scrolls. |  |

| Arabic | English |
|---|---|
| الحديث | Hadith |
| متابعة القراءة | Continue reading |
| صحيح البخاري، كتاب الإيمان، الحديث ١٠ | Sahih al-Bukhari, Book of Faith, hadith 10 |
| ٧٢٧٦ حديثًا في ٩٩ كتابًا | 7276 hadith in 99 books |
| جارٍ التنزيل، ٤٠٪ | Downloading, 40% |
| لم يكتمل التنزيل | Download did not finish |

#### محتويات الكتاب (Book contents)

route. Phones: `hadith-contents`, `hadith-book-offline`.

- **Purpose.** Find a kitab or a hadith number in a book of thousands.
- **Main action.** متابعة القراءة من الحديث ١٠
- **Entry.** A row on الحديث, or «المحتويات» while reading.
- **Layout.** The book name is the one big name, with its real totals. Each row is number, name and count, and the last place is written under its kitab. The jump field and the solid button are docked at the bottom.
- **Gestures.** Tap a row to open the kitab. Typing a name filters the rows; typing a number offers that hadith. The name moves into the top bar on scroll.
- **One hand.** Both the field and the main button sit under the thumb.
- **Accessibility.** A row reads «الإيمان، ٥١ حديثًا، آخر موضع الحديث ١٠». Names wrap to two lines at large text, with the count under them.
- **New data or logic.** Counts per kitab from the bundled index. Jump to a number, with Arabic digits accepted. Real total of search matches: today the list stops at 30 in silence. Corrected kitab names: «بدء الوحي», «الأذان (صفة الصلاة)», «الجزية والموادعة», «الاعتصام بالكتاب والسنة». A list of what is readable offline, per book.

| State | What happens | Copy |
|---|---|---|
| default | 99 kutub, last place in الإيمان. | آخر موضع: الحديث ١٠ |
| never opened | No last place row; the button starts the first hadith. | القراءة من الحديث ١ |
| typing a name | Rows filter as letters arrive, in either digits and without regard to hamza. |  |
| typing a number | One answer row above the list. | الحديث ٦٠٣، كتاب الأذان |
| no match | The list gives way to one sentence. | لا كتاب بهذا الاسم ولا حديث بهذا الرقم |
| never downloaded, no connection | Contents still open; the text page is replaced by the cause and what opens now. | النصوص غير متاحة الآن |
| downloading | The download icon becomes the percent with a cancel button. | إلغاء التنزيل |
| downloaded | The download icon is gone and the line under the name says it. | منزّل على هذا الهاتف |

| Arabic | English |
|---|---|
| ٩٩ كتابًا، ٧٢٧٦ حديثًا | 99 books, 7276 hadith |
| اسم كتاب أو رقم حديث | Book name or hadith number |
| آخر موضع: الحديث ١٠ | Last place: hadith 10 |
| متابعة القراءة من الحديث ١٠ | Continue reading from hadith 10 |
| النصوص غير متاحة الآن | The texts are not available now |
| لا يوجد اتصال بالإنترنت، وهذا الكتاب غير منزّل على هذا الهاتف. | No internet connection, and this book is not downloaded on this device. |
| إعادة المحاولة | Try again |
| المتاح الآن | Available now |
| ما سبق فتحه من نصوصه | The texts already opened |

#### قراءة كتاب (Reading a kitab)

route. Phones: `hadith-kitab`, `hadith-kitab-filter`, `hadith-offline`.

- **Purpose.** Read a kitab from start to end as one text.
- **Main action.** Reading itself; no solid button at rest.
- **Entry.** A row in the contents, or متابعة القراءة.
- **Layout.** The kitab name opens the page, then every hadith whole, with its number in the margin. In a book with more than one grade the word sits under the number and the grade chips are docked with their counts. Otherwise the dock holds المحتويات، بحث and حجم النص. A reading page: its dock takes the place of the tabs, as in the mushaf.
- **Gestures.** Scroll to read; tap a hadith to open its page. The kitab name moves into the top bar on scroll, with the current hadith. بحث in the dock, and the search icon of a book, open البحث limited to this book with the removable chip «في صحيح البخاري».
- **One hand.** Filters and reading tools are docked at the bottom.
- **Accessibility.** Each hadith is one button named by number and grade, followed by its text. The number moves above the text at scale 1.3 and more. Closing dashes stay with the word before them.
- **New data or logic.** Grades need a scholar's check: the source does not say who graded, and unknown values are turned into ضعيف today. Counts per kitab and grade from the bundled index. A list driven by the index (number, kitab, grade) that fetches text as it scrolls. Next and previous that follow the filter. Last place saved while scrolling.

| State | What happens | Copy |
|---|---|---|
| default | كتاب الإيمان from its first hadith. |  |
| filtered | Only the chosen grade; next and previous on a hadith page follow the filter. | الكل ٢٠٥، صحيح ١٣٠، ضعيف ٧٥ |
| filtered to nothing | One sentence and a way back. | لا أحاديث بهذه التصفية، مسح التصفية |
| first load | Number and text-line skeletons in the real layout. |  |
| loading more | One skeleton hadith at the end. |  |
| first load failed | The cause and retry in place of the text. | تعذّر تحميل النصوص |
| loading stopped offline | Loaded text stays; the notice names the last loaded hadith. | توقّف التحميل بعد الحديث ١٠٠ |
| kitab ends | The next kitab name and count open the next stretch of text. | كتاب العلم، ٧٦ حديثًا |
| book ends | One quiet line. | نهاية صحيح البخاري |
| grouped number | Numbers such as 299, 300 and 301 stack in the margin. | ٢٩٩ ٣٠٠ ٣٠١ |
| text missing | The number stays, and the line says the text is absent from the source. | نص هذا الحديث غير متوفر في المصدر |

| Arabic | English |
|---|---|
| صحيح البخاري، الكتاب ٢، ٥١ حديثًا | Sahih al-Bukhari, book 2, 51 hadith |
| سنن ابن ماجه، الكتاب ٨، ٧٥ حديثًا من ٢٠٥ | Sunan Ibn Majah, book 8, 75 of 205 hadith |
| توقّف التحميل بعد الحديث ١٠٠ | Loading stopped after hadith 100 |
| لا يوجد اتصال بالإنترنت. كل ما سبق تحميله متاح للقراءة، وموضع القراءة محفوظ. | No internet connection. Everything already loaded can be read, and the reading place is kept. |
| إعادة المحاولة | Try again |
| المحتويات | Contents |
| حجم النص | Text size |

#### تصفية (Filter)

sheet. Phones: `hadith-filter`.

- **Purpose.** Narrow a book by grade and by kitab.
- **Main action.** None: every choice applies at once and the sheet closes with the X.
- **Entry.** The filter button beside the grade chips. Books with one grade have no filter; their kitab is chosen in المحتويات.
- **Layout.** One sheet holds both questions: grade chips with counts, then a searchable list of kutub. The result is written at the top and changes with each choice.
- **Gestures.** Tap to choose, drag down or X to close. The kitab list scrolls inside the sheet and opens at the chosen one.
- **One hand.** Rows are full width; the grade chips are the same as in the dock, so grade rarely needs the sheet.
- **Accessibility.** Chips and rows are radios in named groups. The result line is announced after each change.
- **New data or logic.** Counts for each grade and kitab together, from the bundled index. Grades need a scholar's check. Kitab search that ignores hamza and accepts Arabic digits.

| State | What happens | Copy |
|---|---|---|
| default | ضعيف in كتاب الجنائز. | ٧٥ حديثًا ضعيفًا في كتاب الجنائز |
| no filter | «مسح التصفية» is off, الكل and كل الكتب are chosen. | ٤٣٤١ حديثًا |
| grade absent from a kitab | Its count is ٠ and the row is off. |  |
| no kitab matches | One sentence; كل الكتب stays. | لا كتاب بهذا الاسم |
| cleared | Both choices reset; the sheet stays open. | مسح التصفية |

| Arabic | English |
|---|---|
| تصفية | Filter |
| مسح التصفية | Clear the filter |
| الدرجة | Grade |
| الكتاب | Book |
| كل الكتب | All books |
| اسم الكتاب أو رقمه | Book name or number |
| الكل، صحيح، حسن، ضعيف | All, sound, good, weak |

#### الحديث (One hadith)

route. Phones: `hadith-page`, `hadith-translation`, `hadith-page-saved`, `hadith-large`.

- **Purpose.** Read, translate, save and share one hadith.
- **Main action.** التالي
- **Entry.** A tap in the text, search, حديث اليوم, the saved list, or an adhkar source.
- **Layout.** The line shows where this hadith stands in its kitab, with a tooth for every ten numbers. The heading has the number and the grade as a small outlined word. Labelled actions and two wide buttons with their numbers are docked below the text. A reading page: its dock takes the place of the tabs, as in the mushaf.
- **Gestures.** Swipe sideways for the next or previous, in reading direction. Scroll for long text. The page opens at the top each time.
- **One hand.** Every action is in the bottom 140px.
- **Accessibility.** The line reads «الحديث ٣ من ٥١ في كتاب الإيمان». The heart carries a pressed state. The English is marked as English and runs left to right.
- **New data or logic.** Copy is new. Shared text should carry the grade, the kitab and Arabic digits. Position inside the kitab from the bundled index. Grades need a scholar's check before they are shown as a ruling. The source gives the narrator in English only. The vocalised Arabic and the English shown here come from a public dataset, checked letter by letter against the app index; vowel marks need a review.

| State | What happens | Copy |
|---|---|---|
| default | Hadith 10 of البخاري. |  |
| translation open | The English takes the lower part, at most 45% of the height, and scrolls there. The Arabic keeps whole lines above it. | الترجمة الإنجليزية |
| no translation | The action is off and says why. | لا ترجمة لهذا الحديث |
| saved | The heart fills and the word changes. | محفوظ |
| not saved yet | Outline heart. | حفظ |
| save failed | The heart goes back and a short message says so. | تعذّر حفظ الحديث |
| copied | Short message. | نُسخ نص الحديث |
| share failed | Short message. | تعذّر فتح نافذة المشاركة |
| crossing a kitab | The button names the next kitab. | التالي: كتاب العلم، الحديث ٥٩ |
| first or last hadith | The button on that side is off. |  |
| loading the next one | The old text stays and the button shows progress in ink. |  |
| next one failed | The same hadith stays and the cause appears above the buttons. | تعذّر تحميل الحديث ١١، إعادة المحاولة |
| text not available | From the saved list or a link, when offline. | نص هذا الحديث غير متاح الآن |
| grouped number | The heading wraps to two lines. | الأحاديث ٢٩٩، ٣٠٠، ٣٠١ |
| large text | At scale 1.7 the two buttons stack, التالي first. |  |

| Arabic | English |
|---|---|
| الحديث ١٠ | Hadith 10 |
| الترجمة | Translation |
| حفظ / محفوظ | Save / Saved |
| نسخ | Copy |
| مشاركة | Share |
| السابق، الحديث ٩ | Previous, hadith 9 |
| التالي، الحديث ١١ | Next, hadith 11 |
| إخفاء الترجمة | Hide the translation |

#### تنزيل كتاب (Download a book)

sheet. Phones: `hadith-download`.

- **Purpose.** Say what a whole-book download means before it starts.
- **Main action.** تنزيل الكتاب
- **Entry.** The download icon in the book contents.
- **Layout.** Four short facts: what opens offline, that the size is unknown, that it runs while the app is open, and where to delete it. The solid button follows, then إلغاء as text.
- **Gestures.** Drag down or إلغاء closes it with nothing started.
- **One hand.** Both buttons are at the bottom edge.
- **Accessibility.** Focus moves to the title, and إلغاء is the last stop. Progress is announced at each quarter only.
- **New data or logic.** The whole step is new: today a tap starts the download at once. Size: unknown today; it can be measured once per book and bundled. Cancel and delete do not exist today, nor does the space used. Connection type and free space checks.

| State | What happens | Copy |
|---|---|---|
| not downloaded | The sheet as drawn. | تنزيل الكتاب |
| size known (later) | The size replaces the unknown line. |  |
| mobile data | One more line when the phone is not on Wi-Fi. | الاتصال الحالي عبر بيانات الهاتف |
| no connection | The button is off and the cause is written. | يلزم اتصال بالإنترنت لبدء التنزيل |
| not enough storage | The button is off and points to storage. | المساحة لا تكفي |
| running | The sheet closes; the percent shows in the contents and on الحديث. | جارٍ التنزيل، ٤٠٪ |
| failed | What was fetched stays, and retry fetches the rest. | لم يكتمل التنزيل، إعادة المحاولة |
| complete | A short message. | اكتمل تنزيل صحيح البخاري |

| Arabic | English |
|---|---|
| تنزيل صحيح البخاري | Download Sahih al-Bukhari |
| كل نصوص الكتاب وترجمتها الإنجليزية، ٧٢٧٦ حديثًا، على هذا الهاتف. | All its texts with the English translation, 7276 hadith, on this device. |
| الحجم غير معروف قبل التنزيل | Size unknown before the download |
| التنزيل يجري والتطبيق مفتوح | It runs while the app is open |
| الحذف متاح في أي وقت | It can be deleted at any time |
| تنزيل الكتاب | Download the book |
| إلغاء | Cancel |

#### الأحاديث المحفوظة (Saved hadith)

route. Phones: `hadith-saved`, `hadith-saved-empty`.

- **Purpose.** Return to a saved hadith by its words.
- **Main action.** None in the list; متابعة القراءة when it is empty.
- **Entry.** The heart on الحديث.
- **Layout.** Saved hadith are grouped by book, in the order of the books list. Each row leads with its kitab and number, then the quoted words «…» whole. The filled heart removes, with undo at the bottom.
- **Gestures.** Tap a row to open the hadith; tap the heart to remove it.
- **One hand.** Undo is above the bottom edge. The hearts are on the left edge.
- **Accessibility.** The heart is named «إزالة الحديث ٩ من الأحاديث المحفوظة». The undo message is announced and stays longer with a screen reader.
- **New data or logic.** Text stored with each saved hadith: today only its book and number are kept. Removal with undo from the list. Quoted words taken from the first «…» in the text; the rest of the text is never split.

| State | What happens | Copy |
|---|---|---|
| default | Five saved. | ٥ أحاديث |
| one removed | Undo stays for six seconds and puts it back in its place. | أُزيل الحديث ٨ من الأحاديث المحفوظة |
| empty | What fills the list, and a way to reading. | لا أحاديث محفوظة بعد |
| empty, nothing read yet | The button opens the books. | كتب الحديث |
| no quoted words | The text starts from its beginning and is cut only between words. |  |
| text not on the device, loading | Two text-line skeletons in the row. |  |
| text not on the device, offline | The row keeps its book, kitab and number. | نص هذا الحديث يحتاج إلى اتصال |
| undo failed | Short message. | تعذّر حفظ الحديث |

| Arabic | English |
|---|---|
| الأحاديث المحفوظة | Saved hadith |
| تراجع | Undo |
| أُزيل الحديث ٨ من الأحاديث المحفوظة | Hadith 8 removed from saved hadith |
| لا أحاديث محفوظة بعد | No saved hadith yet |
| زر «حفظ» أسفل نص كل حديث يضيفه إلى هذه القائمة، والمحفوظ يُقرأ دون اتصال. | The "Save" button under each hadith adds it to this list, and saved ones open offline. |

#### حجم النص (Text size)

sheet. Phones: `hadith-size`.

- **Purpose.** Set the reading size with the real text as the preview.
- **Main action.** None: each step applies at once and the panel closes with the X.
- **Entry.** The Aa icon on a hadith, or حجم النص while reading.
- **Layout.** The panel takes its own space at the bottom, with no scrim, so the hadith above is the preview. Five steps show the same letter at five sizes, each with its name.
- **Gestures.** Tap a step; X or back closes.
- **One hand.** All five steps are in the thumb zone.
- **Accessibility.** The five steps are radios in one group and read by name.
- **New data or logic.** A saved size for hadith text (19, 21, 23, 27 and 32px); no such setting exists today.

| State | What happens | Copy |
|---|---|---|
| default | متوسط is the first setting, 23px. | متوسط |
| chosen | كبير, 27px, as drawn. | كبير |
| system text size | The step multiplies the phone setting; it never replaces it. |  |
| long text | The text stays at the same hadith and ends on a whole line. |  |

| Arabic | English |
|---|---|
| حجم النص | Text size |
| أصغر، صغير، متوسط، كبير، أكبر | Smallest, small, medium, large, largest |
| يسري على نصوص الحديث وترجمتها. | Applies to hadith texts and their translation. |

### البحث (Search)

One field for everything. What the words clearly mean comes first as an answer; the rest follows in groups with true counts.

#### البحث (Search)

route. Phones: `search-recent`, `search-first`, `search-name`, `search-reference`, `search-number`, `search-phrase`, `search-counting`, `search-hadith-offline`, `search-reordered`, `search-none`, `search-dark`, `search-large`.

- **Purpose.** One field for everything: a surah, page, juz, ayah, dhikr or hadith. It answers with the place first, then the groups with true counts.
- **Main action.** Open the answer: «فتح السورة» or «فتح الآية». Phrase and number results have no solid button, because the rows are equal.
- **Entry.** The search button at the end of every tab's top bar, and in the reader's head. The field is focused and the keyboard opens at once. From الأذكار it opens with the الأذكار group first; from inside a book it is limited to that book.
- **Layout.** The field stays at the top. Below it the large answer (only for a surah name or a reference), then ayat, adhkar and hadith. Hadith is last because it is the slow source, so nothing above it moves when its counts arrive. Before typing, recent searches fill the page and one strip above the keyboard opens the pad.
- **Gestures.** Dragging the results hides the keyboard. Tapping a hadith book opens it in place. The keyboard's search key does the same as the solid button, or hides the keyboard when there is none. Back clears nothing: it closes the keyboard, then leaves, and the query is still there when a result is closed.
- **One hand.** Recents, the pad button and the number keys sit in the lower half. The answer button is near the middle while the keyboard is open; results scroll under the thumb.
- **Accessibility.** The field is a search field named «البحث»; the number of results is announced once after a pause and the hadith progress as a polite status. Bold matches are also read whole; group headings are headings, so a screen reader can jump between them. Book rows expose expanded or collapsed.
- **New data or logic.** One search over all sources; surah:ayah and name plus number parsing; recent searches stored on the phone; closest surah name; same words in any order; background count of seven book indexes, one at a time, cancelled by a new query and cached per query (its duration is not measured); a map from normalised to original letters for the bold match; kitab names normalised (Persian kaf, full vowels). The hadith index has no display wording. A page crop of the ayah should replace the typeset ayah in the reference answer.

| State | What happens | Copy |
|---|---|---|
| recent | Up to 10 recent searches, newest first, each with its kind. Tapping one runs it; a cleared list can be restored from the snackbar. | عمليات البحث الأخيرة · مسح · مُسحت عمليات البحث الأخيرة · تراجع |
| first use | No history: four examples that run when tapped. They never appear beside recents. | أمثلة لما يصل إليه البحث |
| surah name | Large name, page, ayah count, open and listen. Then ayat containing the word, adhkar and hadith by book. | فتح السورة · استماع · عرض الكل |
| several surah names | When a word fits more than one surah and none exactly, the surahs are equal rows and there is no large answer. | السور |
| reference | Surah and ayah as numbers or as a name and a number («البقرة ٢٥٥»). The whole ayah is shown under the buttons. | فتح الآية · استماع · التفسير |
| reference out of range | The surah exists but the ayah does not. The surah stays offered. | سورة الكهف ١١٠ آيات. · فتح السورة |
| page or juz | «صفحة ٢٩٤» or «جزء ١٥» written with its word: the surah where it starts is the large name, with one button. | فتح الصفحة · فتح الجزء |
| bare number | Page (1 to 604), juz (1 to 30) and surah (1 to 114) as equal rows; only those that exist are listed. | ثلاثة مواضع برقم ٢٩ · آية بعينها: رقم السورة ثم رقم الآية، مثل ٢٩:٤٥ |
| number out of range | Above 604 no place is offered and the ranges are written. | الصفحات من ١ إلى ٦٠٤، والأجزاء من ١ إلى ٣٠، والسور من ١ إلى ١١٤. |
| phrase | Every matching ayah is equal and whole up to 3; more go behind «عرض الكل». The match is bold. | الآيات · الأذكار · الحديث · في كتابين |
| waiting for typing to pause | Surahs, ayat and adhkar answer within 200 ms and the previous results stay until then. Hadith counting waits for a 500 ms pause and is cancelled by a new query. |  |
| hadith counting | Seven ink segments, one per finished book, with the count in words. Finished books with matches can already be opened; books with none are not listed. | اكتمل البحث في ٤ كتب من ٧ |
| hadith book open | Number, kitab and grade come from the phone at once; the wording loads as each row comes into view, starting from the quoted words. Three are shown, then a row for all of them with book and grade filters. | عرض الأحاديث الخمسة |
| hadith only | No ayah and no dhikr match, but hadith do: one line says so and the hadith follow directly. | لم ترد هذه العبارة في المصحف ولا في الأذكار. |
| offline | The search itself is complete. Number, kitab and grade are readable; the wording says what it needs. Downloaded books show their wording. | لا يوجد اتصال بالإنترنت · نص الحديث يحتاج إلى اتصال. الرقم والكتاب والدرجة متاحة من دونه. · إعادة المحاولة · الكتب المنزّلة تُقرأ كاملة دون اتصال. |
| wording failed for another reason | The same notice with the real cause from the failure; numbers stay. | استغرق الخادم وقتًا طويلًا في الرد. · حدث خطأ في الخادم. · الطلب غير مصرّح به. · حدث خطأ غير متوقع. |
| a book index cannot be read | The segment stays open and the book is named, instead of counting it as zero. | تعذّر البحث في سنن النسائي · إعادة المحاولة |
| other word order | Nothing matches as typed, but the same words appear together. They are shown at once under a label, then one word alone with its counts. | لا نتائج بهذا الترتيب · الكلمات نفسها وردت بترتيب آخر. · كلمة «لدنك» وحدها |
| nothing, a surah name is close | What was searched, then the closest surah name as the one way on. Shown only when one letter differs. | لا نتائج لكلمة «الكهب» · شمل البحث المصحف والأذكار وكتب الحديث السبعة. · أقرب اسم سورة إليها: · البحث عن «الكهف» |
| nothing, no close name | No large name. The heading and what was searched, then one word of the phrase if it has results, otherwise the button that clears the field. | لا نتائج لهذه العبارة · بحث جديد |
| English query | The surah's English name and meaning, adhkar titles and the hadith translation are searched; the ayat are Arabic only. |  |
| recitation playing | The mini player docks at the bottom of the results and hides while the keyboard or the pad is open. |  |
| dark | The same structure on the dark ground. |  |
| large text | One column: the two answer buttons stack, the big name stops growing at 90px and drops its kashida. |  |
| opened from الأذكار | The same page with its group first, then الآيات, then الحديث. |  |
| one book only | Opened from a book. The chip can be removed to search everywhere. | في صحيح البخاري / كل الكتب |
| one book, loading | Row skeletons; the query stays in the field. |  |
| one book, more than shown | The real total is written first. | ٣٠ من ٣٧٣ حديثًا |
| one book, no match | One sentence, with the filter named when one is on. | لا توجد أحاديث مطابقة |
| one book, failed | The cause and a retry; matches keep number, kitab and grade. | يلزم اتصال بالإنترنت لعرض النصوص |

| Arabic | English |
|---|---|
| سورة أو آية أو ذكر أو حديث | Surah, ayah, dhikr or hadith |
| عمليات البحث الأخيرة | Recent searches |
| مسح | Clear |
| أمثلة لما يصل إليه البحث | What search can find |
| الوصول إلى موضع بالأرقام | Go to a place by number |
| سورة وآية | Surah and ayah |
| فتح السورة | Open surah |
| فتح الآية | Open ayah |
| استماع | Listen |
| التفسير | Tafsir |
| الآيات | Ayat |
| الأذكار | Adhkar |
| الحديث | Hadith |
| عرض الكل | Show all |
| في ٧ كتب | In 7 books |
| ثلاثة مواضع برقم ٢٩ | Three places numbered 29 |
| اكتمل البحث في ٤ كتب من ٧ | 4 of 7 books searched |
| عرض الأحاديث الخمسة | Show all five hadith |
| لم ترد هذه العبارة في المصحف ولا في الأذكار. | This phrase is not in the Quran or the adhkar. |
| لا يوجد اتصال بالإنترنت | No internet connection |
| نص الحديث يحتاج إلى اتصال. الرقم والكتاب والدرجة متاحة من دونه. | The hadith wording needs a connection. Its number, kitab and grade do not. |
| إعادة المحاولة | Try again |
| الكتب المنزّلة تُقرأ كاملة دون اتصال. | Downloaded books can be read in full offline. |
| لا نتائج بهذا الترتيب | No results in this order |
| الكلمات نفسها وردت بترتيب آخر. | The same words appear in another order. |
| كلمة «لدنك» وحدها | The word «لدنك» alone |
| لا نتائج لكلمة «الكهب» | No results for «الكهب» |
| شمل البحث المصحف والأذكار وكتب الحديث السبعة. | Searched the Quran, the adhkar and the seven hadith books. |
| أقرب اسم سورة إليها: | Closest surah name: |
| البحث عن «الكهف» | Search for «الكهف» |

#### الآيات المطابقة (All matching ayat)

route. Phones: `search-all`.

- **Purpose.** Every ayah that contains the words, whole, for reading or studying a word.
- **Main action.** Tapping an ayah opens its page with the ayah selected; the saved reading place does not move.
- **Entry.** «عرض الكل» beside the ayat heading in the results.
- **Layout.** The title names the words and the count; the ayat follow in mushaf order, each with its surah, number and page under it.
- **Gestures.** Scroll; tap an ayah. Back returns to the results at the same scroll position.
- **One hand.** Whole rows are the targets, so any part of the text can be tapped.
- **Accessibility.** Each ayah is one button read as text, then surah, number and page. The title is a heading and carries the count.

| State | What happens | Copy |
|---|---|---|
| list | All matches whole, with the match in bold. | آيات فيها «الكهف» · ٤ آيات بترتيب المصحف |
| more than 100 | The first 100 in mushaf order, and the last row says how many remain and how to narrow them. | بقيت ٢٠ آية. إضافة كلمة أخرى تحدّد البحث. |
| large text | The ayat reflow; the caption stays under each one. |  |

| Arabic | English |
|---|---|
| آيات فيها «الكهف» | Ayat with «الكهف» |
| ٤ آيات بترتيب المصحف | 4 ayat, in mushaf order |
| الكهف ٩، صفحة ٢٩٤ | Al-Kahf 9, page 294 |

#### سورة وآية (Surah and ayah pad)

state. Phones: `search-pad`.

- **Purpose.** Reach a known place without typing words, and see the ayah before opening it.
- **Main action.** «فتح» opens the page with the ayah selected.
- **Entry.** «سورة وآية» above the keyboard before typing. The pad takes the keyboard's place, never beside it.
- **Layout.** The place found is written large with its real page lines. Below, three slots (surah, ayah, page) fill each other in, then the digits; «فتح» is the last key, under the thumb.
- **Gestures.** Tap a slot, then digits. The surah slot swaps the digits for the list of 114 surahs with a slider, in the same area; choosing one moves to the ayah. Tapping the field brings the keyboard back.
- **One hand.** Everything pressed is in the lower half; keys are 116 by 54.
- **Accessibility.** Slots are toggle buttons with name and value; a change in one announces the other two. Every key is a named button, and delete is «حذف رقم».
- **New data or logic.** Page to first ayah and ayah to page both ways; the page line crop for any ayah.

| State | What happens | Copy |
|---|---|---|
| ayah | Starts at the last read place, so an empty pad is never shown. | السورة · الآية · أو · الصفحة · فتح |
| choosing a surah | The list replaces the digits, opened at the current surah, with a slider over all 114. |  |
| page | Typing a page changes the surah and ayah to the first ayah that starts on it. |  |
| out of range | The slot keeps the digits, the range is written in the answer area and «فتح» is off. | سورة الكهف ١١٠ آيات. · الصفحات من ١ إلى ٦٠٤. |
| large text | Slots and keys keep their size; the answer area scrolls. |  |

| Arabic | English |
|---|---|
| السورة | Surah |
| الآية | Ayah |
| الصفحة | Page |
| أو | or |
| فتح | Open |
| حذف رقم | Delete digit |
| الآية ١٠، صفحة ٢٩٤، الجزء ١٥ | Ayah 10, page 294, juz 15 |

#### الأحاديث المطابقة (All matching hadith)

route. Phones: none drawn.

- **Purpose.** Read and narrow every matching hadith.
- **Main action.** A row opens the hadith.
- **Entry.** «عرض الأحاديث الخمسة» under the first three hadith of a book, or the الحديث heading.
- **Layout.** The rows of the open book, each with the matched words marked. Book and grade chips are docked at the bottom.
- **Gestures.** Tap a row to open it; back returns to the same row.
- **One hand.** The chips are in the lowest 70 px.
- **Accessibility.** Each row reads number, book, grade, then the text.

| State | What happens | Copy |
|---|---|---|
| list | The true count in the heading. | ٥ أحاديث |
| filtered to nothing | Names the filter and offers to remove it. | لا نتائج مع هذه التصفية / إزالة التصفية |
| wording loading | The rows show number and book; the text is a skeleton. |  |
| offline | Texts not on the phone say so; the downloaded books stay readable. | الكتب المنزّلة تُقرأ كاملة دون اتصال |
| large text | The chips wrap to two rows. |  |

| Arabic | English |
|---|---|
| الأحاديث المطابقة | Matching hadith |

### الإعدادات (Settings and system surfaces)

Every row shows its value. The alerts pages say what is true, what it breaks and one way to fix it. The last phones are what the system draws for the app.

#### الإعدادات (Settings)

route. Phones: `settings-main`, `settings-large`.

- **Purpose.** See every current value at a glance and change one.
- **Main action.** Tap the row to change.
- **Entry.** The settings icon at the top of اليوم.
- **Layout.** Ten rows in four groups, in one screen without scrolling. The value sits at the row end, or under the name when it is long, so most visits need no tap at all.
- **Gestures.** Tap a row. System back returns. No hidden gestures.
- **One hand.** Rows are full width; the prayer rows sit at mid height.
- **Accessibility.** Each row is one button read as name then value. الاهتزاز is a switch whose target is the whole row. Groups have spoken names.
- **New data or logic.** A haptics on/off setting does not exist today. Total storage size must be measured. Resolved calculation method name. The splash setting is removed (launch is at most one second).

| State | What happens | Copy |
|---|---|---|
| default | All values are local, so there is no loading, empty or offline state. |  |
| large text | Above scale 1.3 every value moves under its name. |  |
| language | Opens a two-choice sheet that applies at once and closes with the X. | العربية / English |
| time format | Opens a two-choice sheet that applies at once. | ١٢ ساعة / ٢٤ ساعة |
| alerts need action | The alerts row names the problem instead of the count. | إعداد يحتاج إلى إجراء |
| no prayer enabled | The alerts row says it is off for all prayers. | متوقف لكل الصلوات |
| no location | The calculation row says automatic waits for a location. | تلقائي، بعد تحديد الموقع |

| Arabic | English |
|---|---|
| الإعدادات | Settings |
| المظهر | Appearance |
| اللغة | Language |
| صيغة الوقت | Time format |
| الأذان والتذكيرات | Adhan and reminders |
| ٥ صلوات، التنبيهات تعمل | 5 prayers, alerts working |
| حساب المواقيت | Prayer time calculation |
| القارئ | Reciter |
| عرض المصحف | Mushaf display |
| الاهتزاز | Haptics |
| التنزيلات والمساحة | Downloads and storage |
| عن التطبيق | About |

#### المظهر (Appearance)

route. Phones: `settings-theme`.

- **Purpose.** Choose the app theme by seeing it.
- **Main action.** Tap a preview.
- **Entry.** Settings, المظهر.
- **Layout.** Four previews in a two-by-two grid, each drawn from the real tokens of that theme with the same content. تلقائي shows both halves. The mushaf paper row follows because it depends on the theme.
- **Gestures.** Tap a preview. It applies at once.
- **One hand.** Every preview is about 250 high, reachable with the thumb.
- **Accessibility.** One radio group; each choice reads its name, its description and whether it is checked. The previews themselves are hidden from screen readers.
- **New data or logic.** Follow-the-system theme does not exist today. Existing theme choices must be mapped to the four new ones.

| State | What happens | Copy |
|---|---|---|
| automatic (default) | Follows the phone and switches with it. | يتبع الهاتف |
| light, dark or paper chosen | The whole app changes at once and the ring moves. |  |
| paper chosen by hand | The paper row shows its name and no longer follows the theme. | كريمي |

| Arabic | English |
|---|---|
| تلقائي | Automatic |
| يتبع الهاتف | Follows the phone |
| فاتح | Light |
| داكن | Dark |
| ورقي | Paper |
| يتبع المظهر، ويمكن اختيار لون آخر | Follows the theme; another colour can be chosen |

#### الأذان والتذكيرات (Adhan and reminders)

route. Phones: `settings-alerts`.

- **Purpose.** Know that alerts work and what each prayer does.
- **Main action.** Tap a prayer to open its alert sheet.
- **Entry.** Settings, and «مراجعة الإعدادات» in the sheet shown once after the update.
- **Layout.** The status line comes first because it decides whether the rest matters. Five prayers show time, sound and reminder; under them one sentence names the prayers that ignore silent mode.
- **Gestures.** Tap a prayer row, the status line, the strip row or the method row.
- **One hand.** Prayer rows fill the middle of the screen.
- **Accessibility.** A prayer row reads as one sentence: name, time, sound, reminder. The status line is a live region.
- **New data or logic.** Scheduled-until date must be exposed (the owner removed it once; decision needed). Status unknown must stop reading as working. Sync failure needs a visible message.

| State | What happens | Copy |
|---|---|---|
| working | Status names the last scheduled day. | التنبيهات تعمل |
| off for all prayers | Does not wait for the status check. | متوقف لكل الصلوات |
| notifications off | Warning icon; tapping opens alert status. | الإشعارات غير مسموحة، فلن يصل الأذان |
| needs action | Exact alarms off, category blocked, a missed or late alert, or a restricted battery on Xiaomi. | إعداد يحتاج إلى إجراء |
| status unknown | Never shown as working. | تعذّرت قراءة حالة التنبيهات |
| status loading | A skeleton on the status line only; prayer rows show at once. |  |
| no location or no saved times | Prayer times are hidden and nothing is scheduled. | لا مواقيت محفوظة، فلا تنبيهات مجدولة |
| sync failed | Says it and offers a retry. | تعذّر تحديث التنبيهات |
| no prayer rings in silent | The rule loses its exception. | يتبع الصوت وضع الهاتف الصامت. |
| iPhone | No strip row; short clip. | على iPhone يعمل مقطع قصير من الأذان، ويتبع زر الصامت. |

| Arabic | English |
|---|---|
| التنبيهات تعمل | Alerts are working |
| مجدولة حتى السبت ٢٣ يناير | Scheduled until Saturday 23 January |
| يرن حتى في الوضع الصامت | Rings in silent mode |
| تذكير قبل الصلاة بـ١٥ دقيقة | Reminder 15 minutes before |
| يتبع الصوت وضع الهاتف الصامت، إلا الفجر: يرن حتى في الوضع الصامت. | Sound follows silent mode, except Fajr, which rings even in silent mode. |
| شريط المواقيت | Prayer strip |

#### حالة التنبيهات (Alert status)

route. Phones: `settings-status-ok`, `settings-status-issue`, `settings-status-ios`.

- **Purpose.** Say plainly whether the adhan will arrive, until when, and what to fix.
- **Main action.** Working: «تجربة الأذان». Broken: «فتح الإعداد» for the current step.
- **Entry.** The status line, the late notice («إصلاح»), and the missed-alert sheet. Also the exact-alarm notice on المواقيت.
- **Layout.** The verdict is the largest text, then the last scheduled day on a line that starts now and ends there. Problems open one step at a time; settings the app cannot read are a separate list confirmed by hand.
- **Gestures.** Tap to open the phone setting. Returning re-reads the status and moves to the next step.
- **One hand.** The working state keeps its button in the thumb zone.
- **Accessibility.** The verdict is a live region. Every state has an icon and words. The line is hidden; its dates are read as text.
- **New data or logic.** Last scheduled day on both platforms. Which category is blocked. Confirming the lock-in-recents step. Steps for missing location and ended schedule. Next alert summary.

| State | What happens | Copy |
|---|---|---|
| working, Android | Checks listed with their state; up to 30 cached days run without opening the app. | مجدولة حتى السبت ٢٣ يناير |
| exact alarms off | First step; alerts may be late. | غير مسموحة، فقد يصل الأذان بعد دخول الوقت بدقائق. |
| battery restricted | Second step on Xiaomi; a plain warning row on other brands. | مقيّد، فقد يوقف الهاتف التنبيه بعد إغلاق التطبيق. |
| hand-confirmed step | Checkbox; can be unticked; a missed alert on Xiaomi clears both confirmations. | مؤكَّد باليد / لم يُؤكَّد بعد |
| notifications off | Becomes the only step. | الإشعارات غير مسموحة، فلن يصل الأذان |
| category blocked | Names the blocked category. | تنبيه «الأذان» محجوب في إعدادات الهاتف |
| no location or no saved times | The step is setting the location, so there is no dead end. | لا مواقيت محفوظة. يلزم تحديد الموقع. |
| schedule ended | Opening the app renews it. | انتهت التنبيهات المجدولة |
| missed or late | Names the prayer and time once, above the steps. | تأخّر تنبيه العصر ٤٧ دقيقة |
| iPhone | Clip length, date and the renewal rule. | على iPhone لا تتجدّد إلا بفتح التطبيق، وكل فتح يجدّدها ١٢ يومًا. |
| iPhone with reminders | The span shortens: 60 slots divided by alerts per day. | كل فتح يجدّدها ٦ أيام |
| loading | Skeleton for the verdict and rows. |  |
| unknown | Says it could not be read; the test stays. | تعذّرت قراءة حالة التنبيهات |
| phone setting did not open | Opens app details, or says where to go. | تعذّر فتح الإعداد. مكانه: إعدادات الهاتف، التطبيقات، الفرقان. |

| Arabic | English |
|---|---|
| التنبيهات تعمل | Alerts are working |
| قد يتأخر الأذان | The adhan may be late |
| الخطوة ١ من ٢ | Step 1 of 2 |
| فتح الإعداد | Open the setting |
| لا يستطيع التطبيق قراءة هذه الإعدادات، فيكفي تأكيدها باليد مرة واحدة. | The app cannot read these settings; confirming them by hand once is enough. |
| لا يفحصهما التطبيق، ويتبعهما الصوت | The app does not check these; the sound follows them |

#### تجربة الأذان (Test adhan)

route. Phones: `settings-test`.

- **Purpose.** Hear a real alert for a chosen prayer.
- **Main action.** While waiting: «إلغاء التجربة». While sounding: «إيقاف».
- **Entry.** Alert status, «تجربة الأذان».
- **Layout.** The prayer whose sound will play is the big name, with the seconds under it. The usual reasons for silence are listed before anyone has to ask.
- **Gestures.** Tap another prayer to restart with its sound.
- **One hand.** The cancel button is at the bottom.
- **Accessibility.** The countdown is announced at the start and at arrival, not every second. Prayers are a radio group.
- **New data or logic.** Testing any prayer (today only Dhuhr). A visible countdown, cancel and result.

| State | What happens | Copy |
|---|---|---|
| counting | Five ink segments fill, one a second. | أذان، يصل بعد ٣ ثوانٍ |
| sounding | Solid stop button. | الأذان يعمل الآن |
| finished | Asks nothing; offers to repeat. | وصل التنبيه / إعادة التجربة |
| exact alarms off | Still sent, with the reason it may be late. | المنبهات الدقيقة غير مسموحة، فقد يتأخر الأذان. |
| notifications off | Not sent. | لن يعمل الأذان: الإشعارات غير مسموحة. |
| failed | Retry. | تعذّر جدولة الأذان التجريبي |
| iPhone | Plays the 26-second clip. | مقطع من الأذان، يصل بعد ٣ ثوانٍ |

| Arabic | English |
|---|---|
| صوت صلاة | Sound of |
| أذان، يصل بعد ٣ ثوانٍ | Adhan, arrives in 3 seconds |
| إذا لم يُسمع الصوت | If no sound is heard |
| إلغاء التجربة | Cancel the test |

#### حساب المواقيت (Prayer time calculation)

route. Phones: `settings-method`.

- **Purpose.** Know which method is used and change it.
- **Main action.** Choose a method.
- **Entry.** Settings, the alerts page, and the method row of the الموقع sheet.
- **Layout.** تلقائي comes first and names what it chose and why. مذهب العصر follows, then the 13 named methods, so the longest list is last.
- **Gestures.** Tap to choose; it applies at once and the page stays.
- **One hand.** The two common choices are above the fold.
- **Accessibility.** All methods, automatic included, are one radio group in code; مذهب العصر is a second group. Order of reading matches the page.
- **New data or logic.** The resolved method and country.

| State | What happens | Copy |
|---|---|---|
| automatic, known country | Names the method and the country. | اختيرت لأن الموقع في مصر، وتتغيّر بتغيّر البلد. |
| automatic, country without its own rule | Falls back to the Muslim World League. | رابطة العالم الإسلامي، لعدم وجود طريقة خاصة بالبلد |
| automatic, no location | No method yet. | تُختار بعد تحديد الموقع |
| updating | Old times stay and are marked. | لم تُحدَّث بعد |
| offline | The choice is kept and applied later. | تُطبَّق الطريقة عند الاتصال بالإنترنت |

| Arabic | English |
|---|---|
| حساب المواقيت | Prayer time calculation |
| تلقائي | Automatic |
| مذهب العصر | Asr school |
| طريقة أخرى | Another method |
| يحتاج التغيير إلى الاتصال بالإنترنت لتحميل المواقيت الجديدة، وتبقى المواقيت الحالية حتى يكتمل. | A change needs a connection to load the new times; the current ones stay until it finishes. |

#### شريط المواقيت (Prayer strip)

route. Phones: `settings-strip`.

- **Purpose.** Decide whether the pinned strip shows and how.
- **Main action.** «إظهار الشريط».
- **Entry.** Settings, الأذان والتذكيرات, Android only.
- **Layout.** A live preview built like the real notification is on top; three switches and one look choice follow. OWNER DECISION: three looks replace the 16 tint and marker options.
- **Gestures.** Tap a row to switch. The preview updates at once.
- **One hand.** Switch rows are full width in the middle.
- **Accessibility.** Switch rows are the targets. The look is a radio group. The preview has one spoken label.
- **New data or logic.** Owner decision: drop the 7 highlight, 5 background and 4 marker options. Stored tints must be mapped to one of the three looks.

| State | What happens | Copy |
|---|---|---|
| on, expanded | Preview shows the expanded form. |  |
| on, compact | Preview shows the 48dp form. |  |
| off | Preview dims; the other rows are disabled but readable. | الشريط متوقف |
| on but not showing | Notifications off or category blocked, with a link to alert status. | الشريط مفعّل ولا يظهر لأن الإشعارات غير مسموحة |
| no saved times | Preview uses sample times and says so. | مثال، تظهر المواقيت بعد تحديد الموقع |
| loading | Skeleton in the preview. |  |

| Arabic | English |
|---|---|
| إظهار الشريط | Show the strip |
| عرض موسّع | Expanded view |
| العدّاد | Countdown |
| أرقامه بلغة الهاتف | Its digits follow the phone language |
| لون مساحة الأوقات | Colour of the times area |
| تلقائي مع النظام | Automatic with the system |
| إذا أُزيل الشريط بالسحب، يعود عند الصلاة التالية. | If the strip is swiped away, it returns at the next prayer. |

#### التنزيلات والمساحة (Downloads and storage)

route. Phones: `settings-storage`.

- **Purpose.** See what takes space and remove it safely.
- **Main action.** None solid; delete is outlined and asks first.
- **Entry.** Settings.
- **Layout.** The total is on top. Recitations are grouped by reciter and open in place to surahs; hadith books and tafsir follow the same way. The confirmation replaces the row it belongs to.
- **Gestures.** Tap a reciter to open it, tap the bin to delete.
- **One hand.** Rows open in place, so nothing jumps to the top.
- **Accessibility.** Open rows expose expanded state. Each bin names its surah. The confirmation takes focus.
- **New data or logic.** The whole screen is new: sizes per reciter, surah, book and tafsir. Deleting hadith books and tafsir. Basmala audio stays when a surah is deleted.

| State | What happens | Copy |
|---|---|---|
| default | Sizes in the phone are examples. |  |
| confirm | In place of the row; cancel restores it. | حذف تلاوة سورة الإسراء؟ |
| deleted | Snackbar with the freed space. | حُذفت تلاوة سورة الإسراء |
| downloading | Percent and cancel in the surah row; works only while the app is open. | جارٍ التنزيل ٤٠٪ / إلغاء التنزيل |
| download failed | Finished ayat are kept. | تعذّر التنزيل، إعادة المحاولة |
| ayat cached by listening | Own row under the reciter. | آيات محفوظة أثناء الاستماع |
| empty | Says the mushaf needs nothing. | لا تنزيلات بعد |
| measuring | Skeleton in place of sizes. |  |
| delete failed | The row stays. | تعذّر الحذف |

| Arabic | English |
|---|---|
| المساحة المستخدمة | Space used |
| المصحف والأذكار داخل التطبيق، ولا يحتاجان إلى تنزيل. | The mushaf and adhkar are inside the app and need no download. |
| التلاوات | Recitations |
| كتب الحديث | Hadith books |
| التفسير الميسر | Tafsir Al-Muyassar |
| حذف التنزيل | Delete download |
| إلغاء | Cancel |

#### عن التطبيق (About)

route. Phones: `settings-about`.

- **Purpose.** Version, sources, licences and privacy.
- **Main action.** None.
- **Entry.** Settings.
- **Layout.** The word mark and version, then sources as name and origin, then a privacy text that states what is sent. A contact row joins when the owner gives an address; until then it is not shown.
- **Gestures.** Tap التراخيص.
- **One hand.** The two tappable rows are at the bottom.
- **Accessibility.** Sources are read as term and value. Latin names carry their own direction.
- **New data or logic.** The page is new; version must be read from the build. Contact address from the owner. Tafsir licence and audio caching terms are unresolved. Privacy text needs an owner check; audio, hadith and tafsir are also fetched from the listed sources.

| State | What happens | Copy |
|---|---|---|
| default | Static text. |  |
| licences | A pushed list of packages and fonts. | التراخيص |

| Arabic | English |
|---|---|
| المصادر | Sources |
| الخصوصية | Privacy |
| لا حساب ولا إعلانات. لجلب المواقيت واسم المدينة يُرسل موقع مقرّب إلى نحو كيلومتر إلى aladhan.com وOpenStreetMap. ويبقى الموقع الدقيق على الهاتف. | No account and no ads. To get prayer times and the city name, a location rounded to about one kilometre is sent to aladhan.com and OpenStreetMap. The exact location stays on the device. |
| التراخيص | Licences |

#### إشعارات أندرويد (Android notifications)

os. Phones: `os-shade`, `os-shade-dark`.

- **Purpose.** Give the prayer, the next one, and one useful action without opening the app.
- **Main action.** Adhan: «إيقاف». Late: «إصلاح».
- **Entry.** Sent by the app at prayer times; the strip stays while it is on.
- **Layout.** The system draws the header, the card and the colours around it. The strip is five equal text columns; the current prayer has a thick segment image and the rest a thin one. Day phone cards belong to different moments, named above each.
- **Gestures.** Tap: strip opens اليوم; adhan and reminder open المواقيت; late opens حالة التنبيهات; recitation opens the reader. Swiping the adhan stops it.
- **One hand.** Actions are 48 high.
- **Accessibility.** Each strip column needs a content description such as «الجمعة، ١١:٥٥ ص، الصلاة الحالية». The countdown digits follow the phone language.
- **New data or logic.** Notification taps must carry a destination. The strip must mark the current prayer, not only the next. Content descriptions for the strip.

| State | What happens | Copy |
|---|---|---|
| strip compact | 48dp: name over time, without ص/م. | الجمعة ١١:٥٥ |
| strip expanded | Well under 252dp: day, next prayer, ص/م. | التالية: العصر ٢:٤٣ م |
| strip after Isha | The day stays today and العشاء stays current until Fajr; the next line names tomorrow (today the strip jumps to tomorrow). | التالية: الفجر غدًا ٥:١٥ ص |
| strip countdown off | The header keeps only the app name. |  |
| strip at large text | Expanded is the safe form; compact may clip at 1.3. |  |
| adhan playing | Stop button; stays after the sound ends. | حان وقت صلاة الجمعة / إيقاف |
| tone, vibrate or silent alert | Same words, no action. | حان وقت صلاة العصر |
| reminder | Countdown in the header; removes itself at prayer time. | اقتربت صلاة العصر |
| late | Silent, with minutes and a fix. | حان وقت صلاة العصر منذ ٤٧ دقيقة |
| test | Delivered like the real one. |  |
| recitation playing or paused | Previous, pause or play, next, stop. Compact form keeps the first three. | الكهف، الآية ١٠ |

| Arabic | English |
|---|---|
| حان وقت صلاة الجمعة | It is time for the Jumuah prayer |
| إيقاف | Stop |
| تذكير العصر | Asr reminder |
| اقتربت صلاة العصر | Asr is near |
| حان وقت صلاة العصر منذ ٤٧ دقيقة | Asr began 47 minutes ago |
| تأخّر التنبيه، وقد يكون السبب توفير البطارية. | The alert was late; battery saving may be the cause. |
| إصلاح | Fix |

#### شاشة قفل iPhone (iPhone lock screen)

os. Phones: `os-lock`.

- **Purpose.** Show the prayer and control the recitation without unlocking.
- **Main action.** Pause.
- **Entry.** A prayer alert or a loaded recitation.
- **Layout.** iOS draws everything; the app supplies title, second line and artwork. Transport order follows the system and does not mirror.
- **Gestures.** Tap the alert for المواقيت, tap the recitation for the reader.
- **One hand.** System controls sit in the lower half.
- **Accessibility.** System controls carry their own labels; the title is read as surah then ayah.
- **New data or logic.** Artwork for now playing on iPhone (none today). App name «الفرقان» on iPhone (today "Quran App"). Tap destinations.

| State | What happens | Copy |
|---|---|---|
| prayer alert | No stop action; the clip is 26 seconds and follows the mute switch. | حان وقت صلاة العصر |
| reminder | No countdown and does not remove itself. | اقتربت صلاة العصر |
| recitation playing or paused | Previous, pause or play, next. | الكهف، الآية ١٠ |
| Focus on | The system may hold the alert back. |  |

| Arabic | English |
|---|---|
| العصر | Asr |
| حان وقت صلاة العصر | It is time for the Asr prayer |
| الكهف، الآية ١٠ | Al-Kahf, ayah 10 |

## 14. Flutter map

Tokens live in `lib/config/theme/` as three generated files: `primitives.dart`, `semantic_colors.dart` (one const set per theme) and `paper_colors.dart`. Widgets read only semantic names. `ColorScheme` is built by hand from the table below, not from a seed, because a seed would tint the paper. Fonts are bundled, not fetched.

Text styles set their font features once, in the theme: Fustat `FontFeature.disable('liga')`; Kufam under 40 also `FontFeature.disable('calt')`; countdowns `FontFeature.tabularFigures()`. Each large style clamps its own scale with `MediaQuery.withClampedTextScaling`.

One clock emits once a minute, aligned to the minute and on resume. Only the dot, the thick part of the line and the phrase listen to it. `MushafLines` decodes a crop at display size and keeps it; only the reader holds full pages (about 34 MB each, one neighbour on each side).

Stored settings keep their keys. The four old themes map to light and dark (neutral and slate alike); a missing value becomes automatic. The six papers keep their names. The strip's old tint values are read once and dropped.

### ColorScheme

| Role | Token | Light | Dark | Sepia |
|---|---|---|---|---|
| `primary` | `solid` | `#1D1512` | `#EEE8E4` | `#291A12` |
| `onPrimary` | `onSolid` | `#FCFAF9` | `#110C09` | `#FAF4E8` |
| `primaryContainer` | `wash` | `#E8E2E0` | `#302824` | `#EBDBC2` |
| `onPrimaryContainer` | `onWash` | `#1D1512` | `#EEE8E4` | `#291A12` |
| `secondary` | `ink2` | `#635853` | `#BCB4AF` | `#584032` |
| `onSecondary` | `page` | `#FCFAF9` | `#110C09` | `#F4E9D6` |
| `secondaryContainer` | `sunken` | `#F5F1F0` | `#19120F` | `#EBDBC2` |
| `onSecondaryContainer` | `ink` | `#1D1512` | `#EEE8E4` | `#291A12` |
| `tertiary` | `now` | `#C83820` | `#EE6C55` | `#B83217` |
| `onTertiary` | `page` | `#FCFAF9` | `#110C09` | `#F4E9D6` |
| `tertiaryContainer` | `nowSoft` | `#FEE7E2` | `#551D14` | `#F4CCBE` |
| `onTertiaryContainer` | `ink` | `#1D1512` | `#EEE8E4` | `#291A12` |
| `error` | `bad` | `#97224D` | `#F49BB1` | `#871A3C` |
| `onError` | `onBad` | `#FFFFFF` | `#110C09` | `#FFFFFF` |
| `errorContainer` | `badSoft` | `#FBE7EB` | `#4B1B29` | `#EFCCCF` |
| `onErrorContainer` | `ink` | `#1D1512` | `#EEE8E4` | `#291A12` |
| `surface` | `page` | `#FCFAF9` | `#110C09` | `#F4E9D6` |
| `onSurface` | `ink` | `#1D1512` | `#EEE8E4` | `#291A12` |
| `onSurfaceVariant` | `ink2` | `#635853` | `#BCB4AF` | `#584032` |
| `surfaceContainerLowest` | `raised` | `#FFFFFF` | `#1F1815` | `#FAF4E8` |
| `surfaceContainerLow` | `sunken` | `#F5F1F0` | `#19120F` | `#EBDBC2` |
| `surfaceContainer` | `sunken` | `#F5F1F0` | `#19120F` | `#EBDBC2` |
| `surfaceContainerHigh` | `raised` | `#FFFFFF` | `#1F1815` | `#FAF4E8` |
| `surfaceContainerHighest` | `wash` | `#E8E2E0` | `#302824` | `#EBDBC2` |
| `outline` | `lineStrong` | `#8E847F` | `#786E69` | `#896C55` |
| `outlineVariant` | `line` | `#E8E2E0` | `#342C28` | `#D8C2A4` |
| `inverseSurface` | `solid` | `#1D1512` | `#EEE8E4` | `#291A12` |
| `onInverseSurface` | `onSolid` | `#FCFAF9` | `#110C09` | `#FAF4E8` |
| `inversePrimary` | `wash` | `#E8E2E0` | `#302824` | `#EBDBC2` |
| `scrim` | `scrim` | `#110C09` | `#060302` | `#1A0F08` |
| `shadow` | `scrim` | `#110C09` | `#060302` | `#1A0F08` |
| `surfaceTint` | `transparent` | transparent | transparent | transparent |

### Extensions and constants

| Name | Kind | Fields | Use |
|---|---|---|---|
| FurqanColors | ThemeExtension | now, nowText, nowSoft, wird, onWird, hifz, onHifz, muraja, onMuraja, ok, okSoft, warn, warnSoft, badSoft, ink3, focus, skeleton | Everything ColorScheme has no role for. Read as `context.furqan.now`. |
| PaperColors | ThemeExtension or value class per MushafPaper | paper, ink, ornament, played, selected, note, mode | Six papers plus «تلقائي», which picks cream, night or sepia from the theme. Stored names map one to one. |
| ReadingText | ThemeExtension | name, count, dhikr, hadith, snippet | Text styles outside TextTheme, each with its own scale ceiling. |
| FurqanShape | constants | r1 4, r3 14, r4 24, full; gap 4, 8, 12, 16, 20, 26, 34, 48 | `AppSpace` and `AppRadius` constants, no theme lookup. |
| FurqanMotion | constants | press 120, change 200, open 320, close 220, page 280, settle 700; three curves | Read through `context.motion`, which returns zero durations when `MediaQuery.disableAnimationsOf` is true. |

### TextTheme

| Role | Style | Largest scale |
|---|---|---|
| `displayLarge` | Kufam 800, 72/97 | 125% |
| `ReadingText.count` | Fustat 300, 120/120 | 115% |
| `displaySmall` | Kufam 800, 38/55 | 140% |
| `headlineSmall` | Kufam 700, 24/36 | 160% |
| `titleLarge` | Kufam 700, 20/29 | 150% |
| `titleMedium` | Kufam 700, 19/29 | 200% |
| `bodyLarge` | Fustat 600, 17/26 | 200% |
| `bodyMedium` | Fustat 400, 16/26 | 200% |
| `labelLarge` | Fustat 700, 16/22 | 200% |
| `bodySmall` | Fustat 500, 14/22 | 200% |
| `labelSmall` | Fustat 500, 13/18 | 130% |
| `headlineMedium` | Fustat 600, 30/42 | 150% |
| `ReadingText.dhikr` | Scheherazade New 600, 38/67 | 150% |
| `ReadingText.hadith` | Scheherazade New 500, 23/45 | 200% |
| `ReadingText.snippet` | Scheherazade New 500, 20/36 | 200% |

### Component themes

| Theme | Values |
|---|---|
| `filledButtonTheme / OutlinedButton / TextButton` | min 48x52, radius 14, labelLarge, overlay wash; pressed scale through a small wrapper |
| `iconButtonTheme` | 48x48, 24 icon, stadium |
| `chipTheme` | stadium, 1.5 outline, no checkmark, padding for a 48 target |
| `segmentedButtonTheme` | track sunken, selected raised with 1.5 ink side, 48 high |
| `tabBarTheme` | indicator: LineTabIndicator (8 high, ink), divider 2 line |
| `navigationBarTheme` | height 60, no pill (transparent indicator), LineTabIndicator above, labels always |
| `bottomSheetTheme` | raised, top radius 24, drag handle 36x4, scrim 52% |
| `dialogTheme` | raised, radius 24, inset 26 |
| `snackBarTheme` | floating, solid, radius 14, action underlined |
| `switchTheme / sliderTheme / radioTheme` | as drawn; slider track shape LineTrackShape (8 active, 2 inactive) |
| `dividerTheme` | 1, line |
| `listTileTheme` | min height 64, 20 side padding, titles bodyLarge |

### New widgets

| Widget | What it is | Where | Size | Used by |
|---|---|---|---|---|
| `BigName` | Text with the kashida table and width fallback | core/widgets/type | S | اليوم, المواقيت, المشغّل, الأذكار, البحث, first run |
| `InkLine` | CustomPainter: past, ahead, teeth, dot, flags, handles; one semantics label | core/widgets/line | M | Day, range, mushaf, set, passage |
| `LineTabIndicator` | Decoration for TabBar and NavigationBar | core/widgets/line | S | Tabs, navigation |
| `DayRows` | The day as six rows; also the large-text form of the day line | features/home | M | المواقيت, اليوم above 130% text |
| `MushafLines` | Crops the page art to the lines of an ayah, tinted, decoded at display size | features/surah | M | اليوم, المشغّل, أماكني, share |
| `ReaderSlot` | The one dock under the page and its roles | features/surah | L | Reader |
| `MushafLine` | InkLine with 30 teeth, flags and drag | features/surah | M | الفهرس |
| `FasilFlag` | Named and margin flag | core/widgets | S | Reader, أماكني, اليوم |
| `MiniPlayer` | Docked above the navigation, driven by PlaybackCubit | features/quran_playback | M | Shell |
| `PlayerSheet` | Full player, options swap in place | features/quran_playback | L | Everywhere |
| `CountZone` | Zone, number, DotGrid; Listener per pointer | features/adhkar | M | Session |
| `HadithFlow` | SliverList of numbered text, paged | features/ahadith | M | Reading a kitab |
| `SearchHub` | One field over five sources with one normaliser per source | features/search | L | البحث |
| `StateView` | Empty, error, offline, denied: icon, truth, way out | core/widgets | S | Everywhere |
| `Notice` | Inline notice in four tones | core/widgets | S | Everywhere |
| `AppShell` | StatefulShellRoute with four branches, rail from 600 | config/router | M | Shell |

### New data or logic

| Capability | What is missing |
|---|---|
| City chosen by hand | A bundled city list with coordinates, Arabic names and the English country. It was a non-goal in the last location spec, so it needs your yes. |
| One rule for the prayer now | Shared by اليوم, المواقيت, the strip and the adhkar. Today the app and the strip disagree about sunrise. |
| Month of times | One to two months are already cached; the page and paging are new. |
| Prayer names on cached times | Store the place with each cached month, so old times can say whose they are. |
| Player outside the reader | PlaybackCubit moves to the shell. Options before playing, sleep timer, pause between repeats, reset of repeat at the end. |
| Reciter fields | Person, style and English name. Today there is only one Arabic string. |
| Unified search | Reference parsing, recents, highlight mapping, and a background count over seven hadith books, one at a time. |
| Last place in a hadith book | Book, kitab and number. Next and previous over a filtered set. |
| Count file for hadith | Per kitab and per grade, built once at build time from the bundled index. |
| Clearing a ribbon | With undo. Today a placed فاصل can only be moved. |
| Copying an ayah, spoken ayat | The bundled text is in plain spelling. Tanzil’s Uthmani text would match the page. |
| Storage page | Sizes and deletion for recitations, hadith books and tafsir. |
| Notification destinations | Every tap needs a route. Today they only open the app. |
| Adhkar | PR 28 is merged (v1.4.0), so its data and cubits are ready to use. |

## 15. Order of work

1. Tokens, fonts, type, the shell with four tabs, `BigName`, `InkLine`, `Notice`, `StateView`. The old screens keep working inside the shell.
2. Today and المواقيت, with the one rule for the prayer now. First run and splash.
3. The reader slot, tafsir panel, الفهرس، العرض، الفواصل.
4. The player in the shell, then its new options.
5. Adhkar. Hadith.
6. Search, settings, storage, the strip and the notification routes.

Each step ships alone. Before step 1, the look needs your yes on real phones: Today, the reader and the counting session, in three themes.

## 16. How this was checked, and what was not

**Measured by script, on the drawn screens**
- Contrast of the token pairs in three themes and six papers: every pair passes (4.5 for text, 3 for large text and controls).
- All 153 phones, in light, dark and sepia: text contrast, targets of 48 by 48, a name on every control, text inside the phone, at most one red dot and one solid button on the active layer. No findings were left on the last run.
- The phones on the page match the standalone screens, and the page itself does not scroll sideways at 360, 400, 720 and 1360 wide.
- Surah, juz, page, hadith, kitab, dhikr and search counts against the app’s own data. Typeset ayat and adhkar match the bundled text letter by letter. Hadith wording matches with the vowel marks ignored.

**Read by five reviewers** (consistency, Arabic, truth, coverage, accessibility): 97 findings, many reported by more than one. All were applied, except where a rule was chosen instead: a reading page has no tabs, and an address for contact is left out until there is one.

**Not checked**
- Nothing here has been built in Flutter or run on a phone. Frame times, real font rendering and TalkBack or VoiceOver need step 1 of the build.
- The vowel marks of the hadith texts, the English hadith translation and the wording of the tafsir. They are not in the local data.
- Download sizes, prayer times of the other days of the month and the clip lengths are sample values.
- Only the reader, the first run and المواقيت were looked at again at 360 wide after the fixes.
- The licence for showing the tafsir is still open, as before this work.
