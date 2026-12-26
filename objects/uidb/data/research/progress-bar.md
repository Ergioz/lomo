# Research on the inline linear progress bar used for RAM, Disk, and Battery charge telemetry.

## Round 1 (2026-12-24): Thickness (`4px` vs `6px`) and semantic thresholds

### Why this question exists
While auditing `IslandBatteryMonitor.qml` and `IslandBatteryControl.qml`, inline linear progress bars (`RAM`, `Disk`, battery charge strip) are drawn ad-hoc as `height: 4`, `radius: 2` `softTrack` + `accent` rectangles. Meanwhile, our adopted `UiRingGauge` (`ring-gauge.md`) uses `6px` stroke with semantic thresholds (`< 70%` `accent`, `>= 70%` `warning`, `>= 85%` `danger`), and `UiScrubber` (`scrubber.md`) uses a `6px` resting bar (`radius: 3`). No `progress-bar` entry exists yet in `uidb`.

### Census of our own code
- `objects/notch/notchbattery/qml/IslandBatteryMonitor.qml`: `LinearMetricCard` (`RAM`, `Disk`), `height: 4`, `radius: 2`, `softTrack` + flat `accent` (gradient removed 2026-12-24).
- `objects/notch/notchbattery/qml/IslandBatteryControl.qml`: battery charge bar in `energyFooter`, `height: 4`, `radius: 2`, `softTrack` + flat `accent`.
- `objects/uikit/qml/ui/UiScrubber.qml`: resting bar `6px`, `radius: 3`, `softTrack` + `accent`.
- `objects/uikit/qml/ui/UiRingGauge.qml`: `6px` stroke, `RoundCap`, semantic thresholds `< 70%` `accent`, `>= 70%` `warning`, `>= 85%` `danger`.

### What design systems say
- **Material 3 (`Linear Progress Indicator`)**: default track thickness is `4dp` with rounded caps and dynamic `primary` active indicator over a quieter track. Supports thicker `6–8dp` expressive variants when visual weight matters.
- **Our own kit parity**: `UiRingGauge` and `UiScrubber` both standardized on `6px` (`radius: 3`), one of the `spacing` steps (`3, 4, 6, 8, 12, 16, 24`). Both `4px` and `6px` are valid spacing steps; `6px` matches `UiRingGauge` directly above `RAM` and `Disk` in Monitor!

### Not verified
- Whether battery charge bars should invert semantic thresholds (low battery `< 20%` warning/danger rather than high `>= 70%`).

### Questions for the next round
- Should inline linear progress bars stay `4px` (A), move to `6px` matching `UiScrubber` & `UiRingGauge` (B), or adopt `6px` plus `UiRingGauge`'s semantic thresholds `< 70%` / `>= 70%` / `>= 85%` (C)?

## Round 2 (2026-12-24): Decision — Option C (`6px` semantic thresholds)

The user chose **C**: `6px` height (`radius: 3`), `softTrack` track, flat fill with `UiRingGauge` semantic thresholds (`< 70%` `accent`, `>= 70%` `warning`, `>= 85%` `danger`).

Created:
- Component: `objects/uikit/qml/ui/UiProgressBar.qml`
- Entry: `objects/uidb/data/entries/atoms/progress-bar.md`
- Specimen: `objects/uidb/qml/specimens/ProgressBars.qml`

Migrated `IslandBatteryMonitor.qml` (`RAM` / `Disk`) and `IslandBatteryControl.qml` (battery charge bar, `semantic: false`), removed the line from `objects/uidb/data/backlog.md`, and deleted the closed prototype (`progress-bar.md` and `ProgressBar.qml`).

## Sources
- Material 3 — Progress indicators: https://m3.material.io/components/progress-indicators/specs
- Adopted internal entries: `objects/uidb/data/entries/atoms/ring-gauge.md`, `objects/uidb/data/entries/controls/scrubber.md`

## Media progress in the island ticker (2026-12-26)

The backlog asked whether the now-playing track may use a second token after its `accent` to `secondary` gradient was flattened. The user confirmed flat `accent`: the "never a gradient" rule covers media progress too. No code change.
