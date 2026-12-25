---
id = "ring-gauge"
name = "Ring gauge"
tier = "atoms"
status = "adopted"
tokens = ["space.6", "color.softTrack", "color.accent", "color.warning", "color.danger"]
component = "UiRingGauge"
specimen = "RingGauges"
grounds = ["softCard"]
---
# Ring gauge: a `52px` circular progress ring with a `6px` stroke (`spacing` step `6`, matching `UiScrubber` rest), `softTrack` background, round caps, semantic `accent`/`warning`/`danger` thresholds, and a tabular `12px` bold center label (adopted 2026-12-23, option A of the ring-gauge prototype, research ring-gauge.md).

Used for Monitor telemetry (CPU, MEM, GPU) and Focus countdown (`plain: true`).

## Follows
- Spacing: `6px` stroke width (valid step).
- Scrubber / slider: `softTrack` track, flat `accent` fill, round ends, tabular numerals (`tnum: 1`).

## Imposes
- Default diameter `52px`, stroke width `6px`, `Shape.CurveRenderer`, `RoundCap`.
- Semantic thresholds when not `plain`: `< 70%` `accent`, `>= 70%` `warning`, `>= 85%` `danger`.
- Center text always uses tabular numerals (`tnum: 1`).

## Drift
- `objects/uikit/qml/NotchRingGauge.qml` still uses `strokeWidth: 5` (off `spacing` list) and omits `tnum: 1`.
- `UiRingGauge` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiRingGauge { theme: theme; percent: cpuUsage }
```
