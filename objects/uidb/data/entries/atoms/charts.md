---
id = "charts"
name = "Charts"
tier = "atoms"
status = "adopted"
tokens = ["radius.inner", "space.3", "color.softAccent", "color.accent", "color.fgMuted"]
component = "UiCharts"
specimen = "Charts"
grounds = ["softCard"]
---
# Charts: flat `r4` bars (`gap: 3`, `softAccent` fill, `accent` highlight) and `2px` `accent` line charts (`14%` flat fill, `1px` cursor + `6px` dot), with no gridlines (adopted 2026-12-23, option A of the charts prototype, research charts.md).

Used for Clock Wellbeing/Screen Time bars, Weather 24h scrubbable line charts, and Monitor sparklines.

## Follows
- Radius: floor `4` on bars.
- Spacing: `3` gap between bars, `4` between plot and labels.
- Calm `accent` rule: `softAccent` base bars, `accent` only on the highlighted/active slot and `2px` line stroke.

## Imposes
- No horizontal or vertical gridlines.
- Bar radius is `4` (`gap: 3`), never `r2`.
- Line charts use `2px` `accent` stroke (`RoundCap`, `RoundJoin`) with a flat `14%` `accent` area fill.

## Drift
- `objects/notch/notchclock/qml/NotchBandChart.qml` still uses `radius: 2` on bars.
- `UiCharts` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiCharts {
    theme: theme
    bars: weekValues
    lineValues: hourlyValues
}
```
