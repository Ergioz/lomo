# Research: charts (bar comparison `NotchBandChart`, scrubbable line `NotchScrubChart`, monitor sparklines): what our code does, rules that govern it, and the question to prototype (living document, one section per round).

Feeds a future `charts` entry (and `UiBarChart` / `UiLineChart`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, rules, first question

### What our code does

- **`NotchBandChart.qml`**: bar comparison chart (`chartHeight: 56`, `gap: 3`, **`radius: 2`** below floor `4`), `softAccent` base + semantic `moreColor`/`lessColor` deltas (`warning`/`success`).
- **`NotchScrubChart.qml`**: single-series scrubbable line chart (`plotHeight: 44`, `strokeWidth: 2` `accent`, `withAlpha(accent, 0.14)` fill, `1px` vertical cursor + dot, `axisLabels`).
- **`NotchMonitorNetwork.qml` / `NotchMonitorProcesses.qml`**: inline `Canvas` sparklines.

### Adopted rules that govern it

- **`radius.md`**: floor **`4`** for rounded rectangles (or sharp `2` only as explicit chart-bar exception).
- **`spacing.md`**: `gap: 3` between bars.
- **Calm `accent` rule**: prefer `softAccent` fills and `2px` `accent` lines over solid loud blocks (`month-grid`, `button`, `file-folder-icons`).

### Questions, in the order to prototype (one per prototype)

1. **Bar radius, gridlines and series weight**: flat `r4` bars (`gap: 3`, no gridlines) + `2px` `accent` line (`14%` fill), subtle horizontal gridlines (`1px softBorder`), bolder solid `accent` bars + `3px` line, or today's `NotchBandChart`/`NotchScrubChart` (`r2` bars, no gridlines)?

### Candidates for prototype 1 (`charts`)

Drawn inside a notch `softCard` (`r12`, `pad 8`, `284px` wide) pairing a 7-bar weekly chart above a 24h scrubbable line chart:

- **A: flat `r4` bars + `2px` `accent` line, no gridlines** — **Most uniform** with adopted rules: valid `radius` floor `4` and `spacing` `3`, calm `softAccent` bars, `2px` `accent` line with `14%` fill, zero grid clutter.
- **B: subtle horizontal gridlines (`1px softBorder`, `0.4`) + `r4` bars** — Aids value reading on taller monitor charts. Cost: adds hairline chrome.
- **C: solid `accent` bars + `3px` line** — Louder data contrast. Cost: goes against the calm `softAccent` rule.
- **D: today (`r2` bars, `2px` line, no gridlines)** — Baseline from code (`r2` is below `radius` floor `4`).

### Not verified

- Whether `r4` bars stay visually distinct from rounded pills on very narrow 24-slot hourly charts (where bar width is ~`8px`).

## Round 2 (2026-12-23): decision, A (flat `r4` bars + `2px` line, no gridlines)

The user chose **A**: flat **`r4` bars** (`gap: 3`, `softAccent` base fill, `accent` highlight) paired with **`2px` `accent` line charts** (`14%` flat fill, `1px` cursor + `6px` dot), and **no gridlines**.

Created `data/entries/atoms/charts.md` (`adopted`), `qml/ui/UiCharts.qml`, and `qml/specimens/Charts.qml`. Removed `charts` from `data/backlog.md` and deleted the prototype (`data/prototypes/charts.md`) and its specimen (`qml/prototypes/ChartShapes.qml`).

What it costs: slightly harder to read exact intermediate values without gridlines; relies on interactive scrubbing/labels for precision.

## Round 3 (2026-12-26): decision, the halo of the chart cursor dot

The backlog asked whether a data marker on a line may be a circle with a halo, and the halo's colour. Offered: A `bg` halo (the code), B halo in the card's colour (what `range-bar` does), C flat 6px dot, D no dot. The user chose **B**: 10px circle, 2px `softCard` halo, 6px `accent` core. No prototype. Cost: the chart must sit on `softCard`; on another ground the halo takes that ground's colour.
