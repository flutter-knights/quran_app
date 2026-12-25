---
description: KISS, DRY, separation of concerns, and the app-level design principles
paths: ["lib/**/*.dart"]
---

# Design Principles

Every code change MUST follow:

- **KISS**: no over-engineering, no speculative abstractions.
- **DRY**: reuse existing helpers, base classes, and shared widgets before writing new ones. Check `core-widgets.md`, `feature-widgets.md` and `core-utilities.md` first.
- **Separation of concerns**: one responsibility per layer and class. No API or Hive calls in widgets, no UI logic in repositories.

App-level principles:

1. **Clean Architecture**: Domain, Data and Presentation stay separate, per `architecture.md`.
2. **State**: business logic in Cubits, rendering in widgets, per `state-management-patterns.md`.
3. **Offline first**: prayer times, location, hadith pages, tafsir and reading position are cached in Hive so the app works without a network.
4. **Arabic and RTL first**: every layout must work in RTL, per `localization.md`.
5. **One design**: the spec is `docs/superpowers/specs/2026-12-25-app-design-system-design.md`; colours, type and spacing come from `theming.md`, never from a widget.
6. **One answer first**: a screen opens with what the person came for, one solid button per screen or sheet, and red only for what is happening now.
7. **The Quran text is never changed.** Pages and single ayat are the printed page art; an ayah copied or shared as text is `uthmaniText`, word for word.
8. **Reachable by everyone**: targets of `AppSpace.target` (48), a label on every icon button, text up to 200%, and nothing said by colour alone.
