# Al-Furqan

An Arabic-first Quran app: the mushaf, recitation, hadith, prayer times with adhan alerts, and Qibla.

## Location

**Saved location**:
The one location the app uses for prayer times, alerts and Qibla: the last one it found, kept on the device. It may have coordinates and no city name.
_Avoid_: current location, user location, place

**Location refresh**:
A silent attempt to replace the saved location with where the device is now. It never asks for permission, and a failure leaves the saved location as it was.
_Avoid_: fetch, sync, update

**Location access request**:
The one action that may show the system's location permission dialog, always started by the user's tap.
_Avoid_: permission prompt, ask

**Location issue**:
Why the last location refresh or location access request did not give a saved location: access denied, access blocked, location services off, or unavailable (no fix, or the location could not be saved).
_Avoid_: location error, failure

## Bookmarks

**Place**:
A reading position the user keeps (a فاصل or a saved ayah), listed in «أماكني». Not a geographic location.
_Avoid_: location, bookmark position

## Adhkar

**Dhikr**:
One remembrance or du'a with its words, its repetitions and the hadith or verse it comes from. The plural is adhkar.
_Avoid_: zikr, prayer, item text

**Adhkar set**:
A fixed, ordered list of adhkar that is counted through from beginning to end, such as the morning adhkar.
_Avoid_: session, playlist, category (when counting is meant)

**Occasion**:
A group of du'as for a situation, such as travel, that is read and not counted.
_Avoid_: topic, tag

**Set progress**:
Where the reader is in one adhkar set, how many repetitions of each dhikr are counted and when the set was finished. It is fresh for some hours after the last touch; stale progress is dropped.
_Avoid_: streak, history, score

**Virtue** (الفضل):
What the hadith promises for a dhikr, always quoted, never paraphrased.
_Avoid_: benefit, reward text

**Hadith reference**:
A book and a hadith number. It carries no grade.
_Avoid_: citation, takhrij

**Current set**:
The timed set whose hours it is now, worked out from today's prayer times. There is none between Dhuhr and Asr, and none when no times are known.
_Avoid_: suggested, due, missed

**Settle**:
The pause after a dhikr's last repetition, while leftover taps are ignored, before the next dhikr appears.
_Avoid_: debounce, lock

**Strand**:
The line of beads in the counting zone. A bead is one repetition, never one dhikr.
_Avoid_: progress bar, subha
