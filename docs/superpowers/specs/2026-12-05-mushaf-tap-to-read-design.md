# Mushaf: tap to read, hold for meaning

## Intent
The owner finds Golden Quran's reader behaves better. Bring that behaviour to this reader with today's
features only, as little change as possible, and without confusing users of a multi-feature app.

## Observed in Golden Quran
Slim header while reading; a tap shows or hides the floating controls; a long press on an ayah opens its
actions and its tafsir together, with previous and next.

## Behaviour
| Gesture | Before | After |
|---|---|---|
| Tap the page | selects the ayah (blank paper clears) | shows or hides the bottom bar; with an ayah open, closes it |
| Long press an ayah | same as tap | actions and full tafsir together |
| Finger turns the page | nothing | hides the bottom bar |
| Bottom bar | always takes 64 px from the page | floats over the page; the page is slightly larger (about 2% on a 1080×2424 screen) |

## Decisions (owner delegated them)
1. The running head never hides. It holds back, which a multi-feature app needs.
2. The bar is visible when the reader opens, so nothing has to be discovered to find it.
3. The bar stays visible while a screen reader is on.
4. The bar is hidden while an ayah is open. The ayah's own «استماع من هنا» replaces the bar's «استماع».
5. The player never depends on the bar. Hiding the player with the controls caused earlier bugs.
6. «عند الضغط على الآية» is kept and now means the long press: «المعنى» opens the full sheet,
   «الخيارات» opens the compact leaf.
7. Arriving on an ayah from search or أماكني still shows the compact leaf, so the ayah stays visible.
8. The disabled «لاحقًا» chips, the «المصحف خلفك» line and the cropped ayah strip are removed.
9. The first-open hint is reworded and shown once more to existing users (new persisted key).
10. The system status bar is left as it is.
11. When the bar shows, the page may move up a few pixels so the bar never covers its last line.
12. A long press during a recitation holds the page; closing the sheet resumes following unless the
    reader stepped to another page.

## Approaches
- **Change the gestures over the existing widgets (chosen).** Smallest change; every feature keeps its code.
- Rebuild Golden's floating toolbar, search pill and tab bar: new surfaces that duplicate القائمة and the
  app's own navigation.
- Hide the head as well: closer to Golden, but it removes the visible way out of the reader.

## Non-goals
New features, bottom tabs, a second search entry, hizb or note features.

This reverses the "no hide-on-tap" decision of 2026-11-21 for the bottom bar only.

## Second round: positions, player, loading
The owner asked for Golden Quran's placement of each existing control.

| Golden Quran | Here |
|---|---|
| Surah chip | head, right: opens القائمة |
| Search | head, centre: opens القائمة with the field focused |
| Juz chip | head, left: opens القائمة |
| Bookmark | head, far left: opens أماكني |
| Settings gear | العرض in the bottom bar, in place of القائمة |
| Page chip | footer: page and hizb, opens القائمة |
| Ayah card and sheet | the sheet covers the lower 62%, the held ayah stays highlighted above it; full height under 500 dp |
| Player tiles | القارئ, التكرار and السرعة tiles, each with its own sheet |
| Single tap on an ayah | no highlight in either app |

Back stays because the app has more than the mushaf. Golden Quran's notes, copy, equaliser, translations and
tools grid have no counterpart here and were not added.

A page shows its text and ayah numbers together, behind a skeleton until both are decoded; the head shows a
placeholder while the surah name loads.
