---
id = "waveform"
name = "Waveform"
tier = "atoms"
status = "adopted"
tokens = ["space.3", "color.accent", "color.fgMuted"]
component = "UiWaveform"
specimen = "Waveforms"
grounds = ["softCard"]
---
# Waveform: 4 vertical capsule bars (`3px` wide, `gap: 3`, round ends) in flat `accent` while playing and `fgMuted` at `0.5` opacity when paused, with no gradient (adopted 2026-12-23, option A of the waveform prototype, research waveform.md).

Audio activity indicator used in the idle notch media slot and the expanded Media panel.

## Follows
- Spacing: `3` bar width and `3` gap between bars.
- Flat `accent` rule: no `accent -> secondary` gradient.
- Interaction states: `0.5` opacity when paused/inactive.

## Imposes
- Always 4 bars, `3px` wide, `3px` gap, round ends (`radius: 1.5`).
- Flat `accent` fill while playing; `fgMuted` at `0.5` opacity while paused.
- No `mixColors(accent, secondary)` gradient and no `2.2px` compact step.

## Drift
- `objects/uikit/qml/NotchWaveform.qml` still uses `accent -> secondary` gradient, `2.2px` compact width/gap, and `0.38` paused opacity.
- `UiWaveform` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiWaveform { theme: theme; playing: isPlaying; animate: true }
```
