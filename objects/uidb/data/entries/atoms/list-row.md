---
id = "list-row"
name = "List row"
tier = "atoms"
status = "adopted"
tokens = ["size.30", "space.4", "space.8", "radius.row", "color.softHover", "color.accent"]
component = "UiListRow"
specimen = "ListRows"
grounds = ["softCard"]
---
# List row: 30 high, an icon well of 22, one line of title, the always-visible state at the right, the detail after the title only on the current row, marked by a tone and a 2px round-ended accent line on the left edge (adopted 2026-12-22, research list-row.md).

A row of a list of things the user can act on (networks, devices, settings, files). It carries one line of text. What must be seen without hovering goes at the right edge; an explanation that can wait appears on the current row. The pieces were decided in the entries `size-scale`, `notice` and `interaction-states`; this entry puts them together and fixes the line.

## Follows
- Size scale: 30 (medium), well 22 with an inset of 4.
- Spacing: well to title 8, right margin 8, trailing items 8 apart.
- Radius: the row is 4 inside a window card (6 in the notch cards of padding 6); the well is 4.
- Interaction states: the current item (hover and keys share it, one per list) is the `softHover` tone plus an accent line.
- Notice: the state at the right is a notice, a switch or a value.

## Imposes
- Height 30, no second line of text, ever. A row always has its well, and a well always holds an icon (decided 2026-12-22, list-row research round 6): the well is 22 at x = 4, icon 16 in `fgMuted` (3 around it), the title 11px medium `fg` at x = 34. There is no row without a well: a list made only of text rows is not a case the code has; the choose-one list (the audio picker) is this row plus a selected state (research text-list.md). A row whose content has no natural icon is not drawn in advance: when migration meets one it goes to the queue as a prototype.
- The current row: `softHover` tone (row radius) plus a 2px accent line, 14 high, round ends (radius 1), vertically centred, on the left edge of the row (x 0 to 2, so 2px from the well); square ends, inside the tone or outside the row were the other candidates and lost.
- The detail shows only on the current row, right after the title, behind a dot, 10px `fgMuted`, cut with an ellipsis before the title is.
- At the right edge: the state that must be visible without hover (a notice, a switch, a value), 8 from the edge. Children of the row go there.
- A row has no ring: focus and hover are the same current item.
- Active (the user, 2026-12-22): a row whose thing is on (a connected network, a switch that is on, a running rule) has its icon in accent; the well, the title and the row do not change. It is a different state from selected (the chosen row of a choose-one list) and from current (hover and keys), and the three can be on one row. `UiListRow` does it with `active: true`, set by the owner.
- Selected (a row of a choose-one list such as the audio output; chosen 2026-12-22 as a mix of candidates C and D, research text-list.md): the well is `softAccent` with the icon in accent, the title semibold, and a check in accent at the right edge, after the row's state if it has one. There is no fill on the row and the icon is kept. A selected row can also be the current one (tone and left line on top). `UiListRow` does it with `selected: true`; one row selected per list, the owner sets it.
- One current row per list; the owner sets `current` (the pointer sets it only when it moves, the keys otherwise).
- Multi-column tables and file details views (Thunar T4, decision 2026-12-23, research `dense-list-row.md` option C) reuse this row unchanged (`30` high, `22` well, `16px` icon): no separate dense row atom is introduced.
- Busy (decided 2026-12-23, option C of the busy-row prototype, research `busy.md`): while a row waits for an action (connecting Wi-Fi/Bluetooth, scanning Disk), opacity stays `1.0`, clicks are blocked, the icon well keeps the device glyph, and the trailing slot shows an optional `10px` `fgMuted` label (`busyText`, e.g. `"Connecting…"`) beside a rotating `16px` `accent` `progress_activity` spinner (`gap: 4`, `rightMargin: 8`).

## Drift
- Thunar details view (audit T4) uses `35px` rows with bare `16px` icons instead of this `30px` row with a `22px` well.
- `NotchListRow` is 36 high by default (owners set 34 to 42), the well is 26, it has a second line of 9px detail, its hover bleeds 2px outside the row (radius 10) and its focus is a 1.5px accent ring: all against this entry. Eight users outside the kit.
- The kit's picker (`NotchControlAudioList`) selects with a `softAccent` row fill, a check in place of the icon and a focus ring: all against this entry. Pressed is decided (entry `interaction-states`): a 10 percent layer and 0.98, `UiListRow` does it. Disabled is decided (entry `interaction-states`): `enabled: false` gives 0.5 opacity, no current tone, no click, skipped by the keys.
- The line was not measured on the light palettes and at scale 1.25 (2px is 2.5 device pixels).
- The component is `objects/uidb/qml/ui/UiListRow.qml`; it moves to the kit at migration.

## Snippet
```qml
UiListRow {
    theme: theme
    icon: "bluetooth"
    title: "Bluetooth"
    detail: "2 devices connected"
    current: hovered
    UiNotice { theme: theme; text: "On" }
}
```
