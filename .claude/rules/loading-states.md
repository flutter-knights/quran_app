---
description: Loading states — skeletons via AppSkeleton, never a bare spinner
paths: ["lib/**/*.dart"]
---

# Loading States

**Always skeletonize loading.** Whenever the UI waits on data that is not on screen yet (first load, load more, search, refetch after a filter change, a detail screen), show a skeleton shaped like the real content, never a bare `CircularProgressIndicator` or `LinearProgressIndicator`.

## How
- `SkeletonRows(count:, height:)` (`core/widgets/feedback/app_skeleton.dart`) for a whole list screen. It is a `ListView`, so give it a bounded height; don't put it inside another list.
- `AppSkeleton(child:)` for anything smaller: compose `Bone`, `Bone.text`, `Bone.multiText` or `Bone.square` in the shape of the loaded block (same height, rough line count) so nothing jumps when the data arrives. It takes the skeleton colour from the theme and stops moving when the phone asks for less motion.
- Don't use `Skeletonizer` directly in a feature. `mushaf_page_ink.dart` is the exception: it colours the bones from the reading paper.

## Failed and empty
- A page or list that failed or is empty shows a `StateView`, with a retry `AppButton` when trying again can help. A failed part of a page that still has content shows a `Notice`.
- Keep content that is already on screen when a refresh fails; say it failed beside it.

## Progress over visible content
- A button that is working uses `AppButton(loading: true)`.
- Known progress uses `InkLine` (a position) or `SegmentLine` (counted parts), not a skeleton.
- A row that is fetching in place, under text the person can already read, may show a 3 px `LinearProgressIndicator` (`RoleRow`).
