---
id = "stat-row"
name = "Statistics row"
tier = "atoms"
status = "adopted"
tokens = ["color.fg", "color.fgMuted"]
component = "UiStatRow"
specimen = "StatRows"
grounds = ["softCard"]
---
# Statistics row: two to four figures in equal columns, each value over its label, centred (adopted 2026-12-27, option B of the captures).

The summary above a chart (Focus history): figures to read, not controls. Chosen over the same columns aligned to the left and over value and label on one line, two to a row.

## Follows
- Surfaces: it sits bare in a section, with no tile of its own.

## Imposes
- Value 14 semibold `fg`, label 9 `fgMuted` under it, both centred in the column; the columns are equal.
- No icon, no colour: a figure that needs a state is a notice or a gauge.

## Drift
- None.

## Snippet
```qml
UiStatRow { width: parent.width; theme: theme; items: [{ value: "28m", label: "avg session" }] }
```
