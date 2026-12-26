---
id = "week-strip"
name = "Week strip"
tier = "atoms"
status = "adopted"
tokens = ["radius.inner", "space.3", "color.softAccent", "color.accent", "color.fg"]
component = "UiWeekStrip"
specimen = "WeekStrips"
grounds = ["softCard"]
---
# Week strip: one bar per week, the chosen week in accent among softAccent ones, a dot under this week (adopted 2026-12-26, option A of the week strip prototype, research week-strip.md).

Chooses which week a view shows (Screen time, "Last 8 weeks") and shows how the weeks compare.

## Follows
- Charts: flat `r4` bars, `gap: 3`, `softAccent` with `accent` for the highlighted one, no gridlines.
- Interaction states: hover is a 10 percent `fg` layer over a bar that is not chosen.

## Imposes
- Bars 40 high at most, 4 at least; a 4px `fg` dot 4 under the last bar (this week): 48 high.
- This week is told by the dot, never by a colour of its own.
- The keys that change week belong to the view (Left and Right); the strip takes no focus.

## Drift
- None: Screen time uses `UiWeekStrip` (migrated 2026-12-26).

## Snippet
```qml
UiWeekStrip { width: parent.width; theme: theme; values: weekTotals; chosen: 7 + weekShift; onPicked: i => weekShift = i - 7 }
```
