---
id = "scrubber"
name = "Scrubber"
tier = "controls"
status = "adopted"
tokens = ["size.compact", "space.6", "color.softTrack", "color.accent", "color.fgMuted"]
component = "UiScrubber"
specimen = "Scrubbers"
grounds = ["softCard"]
---
# Scrubber: tabular timestamps flanking a flat `softTrack` + `accent` capsule bar that sits `6px` high at rest and expands to `10px` (matching `UiSlider`) on hover or drag, with no gradient and no thumb (adopted 2026-12-23, option B of the scrubber prototype, research scrubber.md).

Interactive playback seek bar used in the Media panel. It stays quieter than a control slider at rest and matches `slider`'s `10px` capsule grammar when interacted with.

## Follows
- Slider: flat `accent` fill on `softTrack`, no gradient, no floating thumb, expanding to `10px` height (`radius: 5`).
- Size scale: `22` row height (compact).
- Spacing: `6` between each timestamp and the bar.
- Interaction states: non-seekable dims to `0.5` opacity; no `1.5px` focus ring bleeding outside.

## Imposes
- Resting track is `6px` (`radius: 3`), expanding to `10px` (`radius: 5`) in `140 ms OutCubic` on hover/drag.
- Elapsed and remaining timestamps use `10px` medium `fgMuted` with tabular numerals (`tnum: 1`).
- No `accent -> secondary` gradient and no circular thumb.

## Drift
- `objects/notch/notchmedia/qml/NotchScrubber.qml` still uses `4px -> 6px`, `accent -> secondary` gradient, a `10px` white circular thumb on hover, and a `1.5px` focus ring.
- `UiScrubber` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiScrubber {
    theme: theme
    ratio: progress
    leftTime: elapsedText
    rightTime: remainingText
    onReleased: r => seekTo(r)
}
```
