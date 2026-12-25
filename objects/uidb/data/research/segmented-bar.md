# Research on multi-segment proportional allocation bars with a dot legend (Monitor RAM breakdown: App / Cache / Free).

Feeds a possible `segmented-bar` entry (or extends `UiProgressBar`). Nothing here is a rule until the user adopts it. Came from the `NotchMonitorProcesses.qml` audit in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-24): census, systems, first question

### What our code does
- `objects/notch/notchbattery/qml/NotchMonitorProcesses.qml` (`ramBarTrack`): the **only** multi-segment bar in the notch.
  - Height `6px` (`radius: 3`, matching `UiProgressBar`).
  - Three segments separated by `spacing: 3`: `App` (`theme.accent`), `Cache` (`theme.secondary`), `Free` (`theme.softTrack`).
  - Dot legend below (`spacing: 8` between items, `spacing: 4` between `6px` `radius: 3` dot and `fontMicro` `fgMuted` label: `App`, `Cache`).
- **Already adopted atom**: `UiProgressBar.qml` (`height: 6`, `radius: 3`, `softTrack` background, flat fill).

### What design systems say
- **Apple (iOS/macOS Storage / Activity Monitor)**: uses a horizontal stacked bar chart with distinct category colours and a dot legend directly underneath; outer ends are rounded.
- **Microsoft Fluent 2 (`Stacked Bar Chart`)**: linear track displaying proportional segments for resource allocation / storage breakdowns with a compact horizontal legend.
- **GNOME (`GtkLevelBar`)**: discrete capacity track; legends use plain muted text paired with colour swatches.
- **Material Design 3**: no dedicated multi-segment storage bar component (uses stacked bar charts or linear progress indicators; MD3 Segmented Buttons are strictly for selection).
- **Accessibility**: colour alone cannot carry category meaning (WCAG 1.4.1), so every coloured segment must match a named legend item (and screen-reader summary).

### Questions, in the order to prototype (one per prototype)
1. **Should the RAM breakdown keep separated pill segments (`A`), become a continuous stacked bar inside a single `softTrack` (`B`), or simplify to a single-value `UiProgressBar` (`C`) dropping the `Cache` segment and legend?**

### Candidates for prototype 1 (`segmented-bar`)
Drawn inside a real `Monitor › RAM` hero card (`r12`, flat `softCard`, `3.1 GB RAM`, `of 31 GB · Swap 0.0 GB`):

- **A: today — separated `r3` segments (`spacing: 3`) + dot legend** — Matches our current `ramBarTrack` (`height: 6`, `radius: 3`, `App` in `accent`, `Cache` in `secondary`, `Free` in `softTrack`, `6px` dots). Clear distinction between categories. Cost: needs a multi-segment component/variant separate from `UiProgressBar`.
- **B: continuous stacked bar in `softTrack` + dot legend** — Derived from Apple Storage / Fluent stacked bar chart. Single `6px` `r3` `softTrack` background with `App` (`accent`) and `Cache` (`secondary`) placed edge-to-edge (no `3px` gaps), keeping the dot legend below. Cost: slightly tighter visual rhythm at tiny values, no gap between `App` and `Cache`.
- **C: single-value `UiProgressBar` (drop `Cache` + legend)** — Zero new atoms: reuses `UiProgressBar` directly showing `usedGb / totalGb` (`App` only), matching `IslandBatteryMonitor` `RAM` card. Cost: loses the `App` vs `Cache` breakdown inside the RAM detail view.

### Not verified
- Contrast between `theme.accent` and `theme.secondary` segments in light themes (`Ocean`, `Ember`, `Forest`) and monochrome/high-contrast palettes (CVD distinguishability).
- Exact spacing between adjacent segments in macOS/iOS Storage (`1–2px` reported in community specs vs our `3px` spacing list step).

### Sources
- Microsoft Fluent 2 — Stacked Bar Chart: https://fluent2.microsoft.design/
- Material Design 3 — Segmented Buttons (clarifying selection vs data): https://m3.material.io/components/segmented-buttons/overview
- `objects/uikit/qml/ui/UiProgressBar.qml` (adopted single-value `6px` `r3` progress bar)

## Round 2 (2026-12-24): decision, B (continuous stacked bar + 3-item legend)

The user chose **B (continuous stacked bar in a single `6px` `r3` `softTrack`)** and asked to include **Free** in the dot legend so all three visual segments (`App`, `Cache`, `Free`) are explicitly labeled (matching WCAG 1.4.1).

Applied to `objects/notch/notchbattery/qml/NotchMonitorProcesses.qml` (`heroRight` width `124`, legend `spacing: 6`, `6px` `r3` dots in `accent` / `secondary` / `softTrack`). Deleted the closed prototype (`data/prototypes/segmented-bar.md` and `qml/prototypes/SegmentedBarShapes.qml`).

What it costs: slightly wider right visual (`124px` vs `114px`) to fit all three legend items cleanly on one line.
