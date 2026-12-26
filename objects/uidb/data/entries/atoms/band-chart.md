---
id = "band-chart"
name = "Band chart"
tier = "atoms"
status = "adopted"
tokens = ["radius.inner", "space.3", "color.softAccent", "color.accent", "color.fgMuted"]
component = "UiBandChart"
specimen = "BandCharts"
grounds = ["softCard"]
---
# Band chart: bars compared with a baseline, the shared part `softAccent`, what is over it an `accent` band and what is missing a `fgMuted` one, each a 50 percent fill with a 2px top line, in one column square on top and rounded at the bottom (decided 2026-12-26: form, legend, colours and fill, research band-chart.md; keys; focus sessions are not drawn on it).

A bar per slot (hours of a day, days of a week) that says where the value is over or under a baseline, and by how much (Screen time against yesterday and against this week, Focus against last week).

## Follows
- Charts: radius 4 at the bottom, 3 between bars, no gridlines.
- Stacked bar: legend keys are 6px dots, 12 between them.

## Imposes
- One column per slot: the shared part and the band touch, with no notch between them. The top of every bar is square, so that the 2px line is the whole edge; only the bottom is rounded (radius 4). This is the exception of this chart to the radius 4 of `charts`.
- The band is what is over the baseline (`accent`) or what is missing to reach it (`fgMuted`): its colour at 50 percent, closed at the top by a 2px line in the full colour. It is never solid. No difference: one tinted bar.
- The colour says the direction, the same in every chart, never good or bad (screen time and focus have opposite polarity and are seen one after the other). `warning` and `success` are not used here, and the owner does not pick colours.
- A delta written next to the chart follows the same colours: `accent` when up, `fgMuted` when down.
- A chosen slot stays at full strength and the others go to 0.4; nothing is drawn on it (no border).
- The keys choose a slot directly: Left and Right move the chosen slot (the first press lands on the current hour), Esc clears it and a second Esc goes back. The fading is the only mark: the chart draws no focus bar (an exception to `interaction-states`).
- An empty slot keeps a 4 high stub.
- The legend is two keys under the chart, "more than <baseline>" and "less"; the plain bar has no key.
- Without a baseline (`compare: false`) the bars are plain.
- The chart answers one question, the comparison: focus sessions are not drawn on it. Screen time says them in words: at rest a line `Focus 3h 30m · 09:00-10:30, 14:00-16:00` (with more than two sessions, `Focus 3h 30m · 5 sessions`), and a chosen hour adds its minutes after the range (`of 09:00-10:00 · 60m of focus`).

## Drift
- None in Screen time and Focus history (migrated 2026-12-26).
- No colour-blind simulation was run.

## Snippet
```qml
UiBandChart {
    theme: theme
    cur: hoursToday
    prev: hoursYesterday
    labels: ["00", "06", "12", "18"]
    showLegend: true
    versus: "yesterday"
}
```
