---
id = "task-row"
name = "Task row"
tier = "atoms"
status = "adopted"
tokens = ["size.large", "radius.inner", "icon.micro", "color.softHover", "color.danger"]
component = "UiTaskRow"
specimen = "TaskRows"
grounds = ["softCard"]
---
# Task row: a checkbox box, the title over its due date, a delete button on hover or keys, 38 high (adopted 2026-12-26, option A of the task row prototype, research task-row.md).

A thing to do that is ticked from the list itself. The whole row toggles it.

## Follows
- List row: the two line row, 38 high, radius 4.
- Checkbox: the 16px box, radius 4, `softIconWell` or `softAccent` with a 10px check.
- Icon button: the dense delete button in the `danger` tone.
- Interaction states: hover is `theme.currentFill(item)` (`softHover`, white in a light section); the keys add the 2px accent line (18 high); pressed is 10 percent `fg` and 0.98.

## Imposes
- Title 11px medium; done: struck and `fgMuted`. Under it `Due <date>`, 10px, `danger` when overdue and not done; without a date the title is centred.
- The delete button shows only on hover or keyboard focus. Systems read (GNOME, Carbon) show such actions always: the user chose the quieter row.
- The owner holds the task and applies `toggled` and `removed`.

## Drift
- None: the Calendar's task list uses `UiTaskRow` (migrated 2026-12-26).

## Snippet
```qml
UiTaskRow { width: parent.width; theme: theme; title: task.title; due: dueText; overdue: late; done: task.done }
```
