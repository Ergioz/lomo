---
id = "month-grid"
name = "Month grid"
tier = "containers"
status = "adopted"
tokens = ["size.small", "radius.control", "space.3", "space.4", "color.softAccent", "color.softHover", "color.accent"]
component = "UiMonthGrid"
specimen = "MonthGrids"
grounds = ["softCard"]
---
# Month grid: dense `26px` `UiIconButton` month arrows over flat `r6` `26px` day cells with no solid `accent` fill — `today` is `softAccent` + bold `accent`, `selected` is `softHover` + semibold `fg`, and event dots sit `3px` apart (adopted 2026-12-23, option A-soft, research month-grid.md).

Calendar grid for the Clock panel. Eliminates the solid `accent` block on `today` so it stays consistent with `button`, `segmented-control`, `checkbox`, and `file-folder-icons`.

## Follows
- Size scale: `26` (small) for day cells and dense `UiIconButton` header arrows.
- Radius: notch control `6` on day cells inside `softCard` (`r12`, `pad 6`).
- Spacing: `4` between header/weekday/grid rows, `3` between event dots and between arrow buttons.
- Interaction states: no `1.5px` focus ring; hover/focus share `softHover`.

## Imposes
- Today uses `softAccent` fill + bold `accent` text (never solid `accent` fill with `accentFg`).
- Selected uses `softHover` fill + semibold `fg` text.
- When a cell has event dots (`3x3`, `spacing: 3`, `bottomMargin: 3`), shift the day number up by `2px` so number and dots never crowd.

## Drift
- `objects/notch/notchclock/qml/NotchMonthGrid.qml` still uses `r8` cells (`30x24`), `24px` arrows, solid `accent` today fill, `1.5px` accent focus ring, and `spacing: 2` dots.
- `UiMonthGrid` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiMonthGrid {
    theme: theme
    title: "December 2026"
    days: monthCells
    onDayClicked: d => selectDay(d)
    onMonthStep: delta => stepMonth(delta)
}
```
