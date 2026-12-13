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
