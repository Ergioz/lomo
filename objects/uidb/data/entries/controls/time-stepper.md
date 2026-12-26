---
id = "time-stepper"
name = "Time stepper"
tier = "controls"
status = "adopted"
tokens = ["size.small", "radius.control", "icon.small", "space.6"]
component = "UiTimeStepper"
specimen = "TimeSteppers"
grounds = ["softCard"]
---
# Time stepper: two dense icon buttons around a label and a time of day, no box, 26 high (adopted 2026-12-26, option A of the time stepper prototype, research time-stepper.md).

Sets a time of day in steps (the Start and End of the Night view's schedule). There is no typing.

## Follows
- Icon button: dense 26, `softDeep` at rest, `remove` and `add` at 16, its pressed, disabled and tooltip rules.
- Size scale: `26` (small step).
- Spacing: `6` between two steppers on one line.

## Imposes
- No box around the pair and no muted label apart: the label and the time are one centred text, 11px semibold, tabular.
- A step is 15 minutes and wraps over midnight. The owner holds the time and applies `stepped`.
- The key position is the `current` look of the icon button (`earlierCurrent`, `laterCurrent`): nothing of its own is added.

## Drift
- None: the Night view uses `UiTimeStepper` (migrated 2026-12-26); with the schedule off the text is muted (`dimmed`) and the buttons stay usable, because stepping a time turns the schedule on.

## Snippet
```qml
UiTimeStepper { theme: theme; label: "Start"; minutes: 1140; onStepped: delta => shift(delta) }
```
