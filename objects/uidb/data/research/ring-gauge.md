# Research: the ring gauge (Monitor CPU/GPU/RAM telemetry and Focus countdown): what our code does, rules that govern it, and the question to prototype (living document, one section per round).

Feeds a future `ring-gauge` entry (and `UiRingGauge`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, rules, first question

### What our code does

- **`objects/uikit/qml/NotchRingGauge.qml`**:
  - `diameter: 52`, `strokeWidth: 5` (`Shape.CurveRenderer`, `RoundCap`).
  - Track: `theme.softTrack`. Active arc: `accent` (`< 70%`), `warning` (`>= 70%`), `danger` (`>= 85%`), or custom `tint` when `plain: true` (Focus countdown).
  - Center label: `12px` bold `fg` (`"—"` in `fgMuted` when unavailable). Missing tabular numerals (`tnum: 1`).

### Adopted rules that govern it

- **`slider.md` & `scrubber.md`**: `softTrack` background, flat `accent` fill, round ends, tabular numerals (`tnum: 1`). Scrubber resting thickness is **`6px`** (valid `spacing` step).
- **`spacing.md`**: allowed steps include `4`, `6`, `8` (not `5`).

### Questions, in the order to prototype (one per prototype)

1. **Stroke thickness**: `6px` (matches `scrubber` rest thickness and `spacing` list), `4px` (lighter telemetry ring), `8px` (bolder ring), or today's `5px` (`NotchRingGauge`)?

### Candidates for prototype 1 (`ring-gauge`)

Drawn inside a notch `softCard` (`r12`, `pad 12`, `268px` wide) showing 3 gauges (`CPU 42%` `accent`, `MEM 76%` `warning`, `GPU 91%` `danger`):

- **A: `strokeWidth: 6` (matches `scrubber` rest)** — **Most uniform** with adopted rules: valid `spacing` step (`6`), matches `scrubber` resting bar thickness, adds `tnum: 1`.
- **B: `strokeWidth: 4` (lighter)** — Airier ring that leaves more room around the `12px` label. Valid `spacing` step (`4`).
- **C: `strokeWidth: 8` (bolder)** — Stronger visual presence closer to `UiSlider`'s `10px` bar. Cost: slightly tight inner hole at `52px` diameter.
- **D: today (`NotchRingGauge`, `strokeWidth: 5`)** — Baseline: `5px` (off `spacing` list), no `tnum: 1`.

### Not verified

- CurveRenderer anti-aliasing crispness of `4px` vs `6px` arcs at scale `1.25` on the laptop.

## Round 2 (2026-12-23): decision, A (`strokeWidth: 6`, tabular numerals)

The user chose **A**: `52px` diameter, **`6px` stroke** (`spacing` step `6`, matching `UiScrubber` rest), `softTrack` background, round caps, semantic `accent`/`warning`/`danger` thresholds, and tabular `12px` bold numerals (`tnum: 1`).

Created `data/entries/atoms/ring-gauge.md` (`adopted`), `qml/ui/UiRingGauge.qml`, and `qml/specimens/RingGauges.qml`. Removed `ring gauge` from `data/backlog.md` and deleted the prototype (`data/prototypes/ring-gauge.md`) and its specimen (`qml/prototypes/RingGaugeShapes.qml`).

What it costs: `1px` thicker than the previous `5px` ring; keeps the whole system on valid `spacing` steps.
