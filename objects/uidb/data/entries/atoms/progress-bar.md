---
id = "progress-bar"
name = "Progress bar"
tier = "atoms"
status = "adopted"
tokens = ["space.6", "color.softTrack", "color.accent", "color.warning", "color.danger"]
component = "UiProgressBar"
specimen = "ProgressBars"
grounds = ["softCard"]
---
# Progress bar: a `6px` linear bar (`radius: 3`) with `softTrack` background, flat fill, and `UiRingGauge`-matching semantic thresholds `< 70%` `accent`, `>= 70%` `warning`, `>= 85%` `danger` (adopted 2026-12-24, option C of the progress-bar prototype, research progress-bar.md).

Used for inline RAM, Disk, and Battery charge telemetry; the flat fill also holds for the now-playing track of the island ticker (`semantic: false` in spirit, confirmed 2026-12-26). Shares its `6px` (`radius: 3`) thickness with `UiRingGauge` stroke and `UiScrubber` at rest.

## Follows
- Spacing: `6px` height (`radius: 3`).
- Ring gauge / Scrubber: `softTrack` track, flat fill (no gradient), semantic thresholds `< 70%` `accent`, `>= 70%` `warning`, `>= 85%` `danger`.

## Imposes
- Height `6px`, `radius: 3` (full pill caps).
- Track `softTrack`; flat fill (never a gradient).
- When `semantic: true` (default for usage metrics like RAM/Disk): `< 70%` `accent`, `>= 70%` `warning`, `>= 85%` `danger`.
- For non-warning bars (e.g. battery charge until low-battery thresholds are decided), set `semantic: false`.
- Not interactive: no hover, no press, no focus.

## Drift
- None in `IslandBatteryMonitor.qml` and `IslandBatteryControl.qml` (migrated 2026-12-24). Other monitor sub-views will migrate as they are audited.

## Snippet
```qml
UiProgressBar { width: parent.width; theme: theme; percent: 74 }
```
