# Research: the task row of the Calendar (box, title, due date, delete), one section per round.

Feeds a rule of `list-row` or a new entry. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-26): census, sources, first question

### What our code does

`IslandClockCalendar.qml`, Tasks: a hand-drawn 36 high row (off the size scale), a 16px box as in `checkbox`, the title at 12px struck when done, `Due <date>` under it (red when overdue), and a delete button shown on hover or keys. A click toggles the task.

### What the sources say

- GNOME HIG, boxed lists: several texts in a row are told apart by size, weight and colour; a row with controls has one, at most two; an editable list puts a remove button at the end of each row (shown always).
- Carbon, contained list: a row may have several lines and inline actions such as dismiss.
- Apple HIG, lists and tables: a checkmark says a row is selected; editing is a mode.
- Sample code (hobby pens, not guidance): the due date under the title, red when overdue; delete shown on hover.

### Candidates of prototype 1 (`task-row`)

- A: the two line list row (38): box, title over the due date, delete on hover or keys.
- B: one line (30): box, title, the date at the right; delete takes the date's place on hover or keys.
- C: as A, but delete always shown (GNOME).
- D: today (36).

### Not verified

- No system guidance found on a due date's place or on hover-only delete; Material lists not read (page 404).

## Sources

- GNOME HIG, [Boxed lists](https://developer.gnome.org/hig/patterns/containers/boxed-lists.html)
- Carbon, [Contained list](https://carbondesignsystem.com/components/contained-list/usage/)
- Apple HIG, [Lists and tables](https://developer.apple.com/design/human-interface-guidelines/lists-and-tables)

## Round 2 (2026-12-26): decision, A (two lines)

The user chose A: the entry `task-row`, component `UiTaskRow`. The prototype and its specimen are deleted.

What it costs: rows of 38 (fewer tasks in view than with one line), and deleting is not visible until the row is pointed at.
