# Research: the waveform (4-bar audio visualizer in Media panel and idle notch): what our code does, rules that govern it, and the question to prototype (living document, one section per round).

Feeds a future `waveform` entry (and `UiWaveform`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, rules, first question

### What our code does

- **`objects/uikit/qml/NotchWaveform.qml`**:
  - 4 vertical capsule bars (`radius: width / 2`).
  - `compact`: `width: 2.2`, `spacing: 2.2` (off `spacing` list). Normal: `width: 3`, `spacing: 3`.
  - Color: **`mixColors(accent, secondary, pos)` gradient** across the 4 bars while playing; `fgMuted` at `0.38` when paused.

### Adopted rules that govern it

- **`spacing.md`**: valid step **`3`** (not `2.2`).
- **Flat `accent` rule** (`slider.md`, `scrubber.md`, `ring-gauge.md`, `charts.md`): no `accent -> secondary` gradient.
- **`interaction-states.md`**: `0.5` opacity for inactive/paused dimming (instead of `0.38`).

### Questions, in the order to prototype (one per prototype)

1. **Color and bar width**: flat `accent` (`3px` bars, `gap: 3`, paused `fgMuted` `0.5`), monochrome `fg` (`3px` bars, `gap: 3`), bolder `4px` flat `accent` bars, or today's `NotchWaveform` (`accent -> secondary` gradient, `2.2px` compact)?

### Candidates for prototype 1 (`waveform`)

Drawn inside a notch `softCard` (`r12`, `pad 12`) showing **playing** and **paused** states side by side:

- **A: flat `accent` (`3px` bars, `gap: 3`)** — **Most uniform** with adopted rules: valid `spacing` step `3`, drops the `accent -> secondary` gradient, uses `0.5` opacity when paused.
- **B: monochrome `fg` (`3px` bars, `gap: 3`)** — Quietest option; saves `accent` strictly for interactive controls.
- **C: bolder flat `accent` (`4px` bars, `gap: 3`)** — Slightly thicker capsule bars matching `radius` floor scale feel.
- **D: today (`NotchWaveform`, gradient)** — Baseline: `accent -> secondary` gradient, `0.38` paused opacity.

### Not verified

- Optical crispness of `3px` vs `2.2px` bars in the idle notch at scale `1.25`.

## Round 2 (2026-12-23): decision, A (flat `accent`, `3px` bars, `gap: 3`)

The user chose **A**: 4 vertical capsule bars (`3px` wide, `gap: 3`, round ends) in flat **`accent`** while playing and **`fgMuted` at `0.5` opacity** when paused, dropping the `accent -> secondary` gradient.

Created `data/entries/atoms/waveform.md` (`adopted`), `qml/ui/UiWaveform.qml`, and `qml/specimens/Waveforms.qml`. Removed `waveform` from `data/backlog.md` and deleted the prototype (`data/prototypes/waveform.md`) and its specimen (`qml/prototypes/WaveformShapes.qml`).

What it costs: loses the subtle two-tone gradient of the original waveform; completes full consistency across `slider`, `scrubber`, `ring-gauge`, `charts`, and `waveform`.
