---
id = "icon-button"
name = "Icon button"
tier = "controls"
status = "adopted"
tokens = ["size.small", "size.medium", "radius.control", "color.softDeep", "color.softHover"]
component = "UiIconButton"
specimen = "IconButtons"
grounds = ["softCard"]
---
# Icon button: a button that is only a glyph, 26 high in dense places and 30 otherwise, filled at rest like the text button (adopted 2026-12-23: rest look, tones, on state, danger arm and glyph size decided).

An icon button runs an action that a glyph names well enough (refresh, add, search, settings, remove). It always has a name: the tooltip and the accessible name. It is the base of the close and new-tab buttons of the tab.

## Follows
- Size scale: a square 26 (small) in dense places and in a card, 30 (medium) otherwise.
- Corner radius: 6 in a notch card, 4 in a window, like the text button.
- Interaction states: the current item (pointer or keys, one look) is the soft tone with the glyph in `fg`; the keys add the 2px accent line on the left edge (entry `interaction-states`); pressed is a 10 percent layer and 0.98; disabled is 0.5 and takes the pointer and the keys away.
- Icon style: an outlined glyph, 16 (the small icon size).
- Tooltip: the name shows below it after 500 ms (at once with the keys).
- Button: the same rest look, a `softDeep` fill.

## Imposes
- A `softDeep` fill at rest (chosen by the user over no fill and over a filled main action), the glyph in `fgMuted`; no outline, no gradient, no ring.
- Current item: the `softHover` tone and the glyph in `fg`; reached with the keys it also has the 2px `accent` line on the left edge, the pointer never draws it (entry `interaction-states`).
- A `label` always: the accessible name and the tooltip text. An icon button without one is not allowed.
- Tones (chosen 2026-12-22, option C of the tones prototype: the glyph colour only, nothing filled): `muted` (default), `accent` for the main action of a view and for a highlighted one, `danger` for a destructive action, `success` for a start. A tone changes the glyph colour and nothing else: the fill at rest is always `softDeep`, there is no accent fill and no gradient. The main action is therefore an accent glyph (4.29:1 on the fill in light, a glyph needs 3:1), no stronger than a highlighted secondary. The `fg` tone and `emphasis` of today go.
- On (the on state of a view switch: the sidebar open, a list grouped, a radio on; chosen 2026-12-22 as option D of the on-state prototype, then the line removed the same day, so the look is option A): a `softAccent` fill and the glyph in accent, no line. It is told from the accent tone (the main action: a glyph in accent on the neutral fill) by the fill. The current item (hover or keys) shows the `softHover` tone but keeps the accent glyph. `UiIconButton` does it with `on: true`; the owner sets it. It is a state, not a choice: one button can be on while others are off.
- A `danger` button arms first, like the text button: the first press turns the fill into `softDanger` (the owner sets `armed`) and a second press confirms; an irreversible action is never one press.
- Enter and Space press it when it has the keyboard.

## Drift
- `NotchIconButton` (kit, 45 uses) is 32 high (26 in 12 uses, 24 in 9), radius 10, has no fill at rest, tints its glyph (accent about 18 uses, danger 5, fg 2, success 1), and draws `emphasis` as a gradient, `toggled` as a `softAccent` fill, `focused` as a ring and `available` as 0.38 opacity: all against this entry. It becomes this button; the uses with a tone or `emphasis` wait for the next questions.
- Not decided: nothing is open for the glyph; the glyph size is decided (16, entry `icon-size`). Of the old tones only `fg` (2 uses) is dropped; `emphasis` (11 uses) becomes the accent tone.
- The component is `objects/uidb/qml/ui/UiIconButton.qml`; it moves to the kit at migration.

## Snippet
```qml
UiIconButton { theme: theme; icon: "refresh"; label: "Refresh"; onClicked: reload() }
UiIconButton { theme: theme; icon: "add"; label: "Add"; tone: "accent" }
UiIconButton { theme: theme; icon: "menu"; label: "Sidebar"; on: sidebarOpen }
UiIconButton { theme: theme; icon: "stop"; label: "Stop"; tone: "danger"; armed: stopArmed }
UiIconButton { theme: theme; icon: "more_horiz"; label: "More"; dense: false }
```
