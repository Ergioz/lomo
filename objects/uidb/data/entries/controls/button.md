---
id = "button"
name = "Button"
tier = "controls"
status = "adopted"
tokens = ["size.small", "size.medium", "radius.control"]
component = "UiButton"
specimen = "ButtonRow"
grounds = ["softCard"]
---
# Button: a text action, 26 high in dense places and 30 otherwise, filled at rest (adopted 2026-12-23: rest look, padding, icon, main, danger and busy with hover tooltip decided).

A button runs an action the user chooses (Trust, Forget, Cancel, Save). It replaces the pill when the pill was an action. It is for actions; a state is a notice, a choice among a few is a segmented control, an on or off setting is a switch.

## Follows
- Size scale: 26 (small) in dense places and in a card, 30 (medium) by default.
- Corner radius: a control in a notch card (card 12, padding 6) has radius 6; in a window, 4.
- Interaction states: the pointer gives the soft tone alone; the keys add the 2px `accent` bar on the left edge (entry `interaction-states`; 2026-12-26, option A of the captures, over the tone alone decided on 2026-12-22).

## Imposes
- Secondary (the neutral kind): a `softDeep` fill, the label in `fg`, 11px semibold, no outline. Current item: the `softHover` tone, with no line under the label; the keys add the left bar. (Rest look decided on the rest-look prototype, filled against ghost and soft accent.) In a light section of a page card the fill is white and the current item is `theme.hoverFill` (entry `surfaces`).
- Main action (chosen 2026-12-23, option A of the main-action prototype): the neutral button with its label in `accent` (`main: true`), no fill of its own, the one such button of a view. This is the rule of the icon button (an accent glyph, nothing filled). The contrast of the accent label on the neutral fill is 10.46:1 dark and 4.29:1 light (Ocean), under 4.5 for 11px text in light: accepted with the choice. A main action and a plain button differ by colour only. There is no `primary` kind and no accent fill for a button; a destructive button is never the main action.
- Danger (decided 2026-12-22, option A of the danger prototype): the same neutral fill with the label in the danger colour; an irreversible action arms first (the first press turns the label into the question, "Forget?") and then takes the `softDanger` fill with the red label; a second press confirms. A destructive button is never the primary.
- Icon (chosen 2026-12-23, option B of the button-icon prototype): an optional 16 outlined glyph at the left of the label, in the colour of the label (decided 2026-12-23, option A of the button-icon-color prototype: `fg` on neutral, `accent` on `main`, `danger` on `danger`/`armed`); 6 at the icon side, a gap of 4 between icon and label, 8 at the label side (so Scan is about 56 wide). No icon at the right (no case has one). The icon-only action is the icon button.
- Padding (chosen 2026-12-22, option A of the button-padding prototype): 8 on each side, so a button is its label plus 16, the same as a tab; it hugs its label and never stretches to fill a row.
- Busy (chosen 2026-12-23, option A of the busy prototype, research `busy.md`): while waiting for an action, the button keeps its exact width and full opacity (1.0, never dimmed like `disabled` 0.5); its content is hidden and a rotating 16px `progress_activity` glyph (900 ms loop) sits centred in its place. Clicks and activation are blocked, and keyboard focus is skipped (`activeFocusOnTab: false`, like `disabled`; decision 2026-12-23). On hover (500 ms delay), a `UiTooltip` describes what the button is (`busyText`, defaulting to `text`), because the label is hidden while busy.
- No hairline outline (decision 13 of the kit): the neutral `NotchButton` of today draws a 1px one.
- Enter and Space press it when it has the keyboard.

## Drift
- `NotchButton` is 32 high, radius 10, content + 28 wide, with the `primary` (accent fill) and `soft` kinds that the entry no longer has (they are used only by the gallery), a 1px outline on the neutral kind and a 1.5px focus ring; the pill is used as an action about 20 times in the notch at 22 or 24 high; Obsidian and Thunar draw their own buttons at 30 or 32. All become this button.
- Disabled is decided (entry `interaction-states`: 0.5 opacity, no hover or click, not reachable with the keys); `UiButton` does it with `enabled: false`. Pressed is decided (entry `interaction-states`: a 10 percent layer and 0.98); `UiButton` does it. Busy is decided (option A with tooltip); `UiButton` does it with `busy: true` and optional `busyText` (the old `NotchButton` uses `opacity: 0.65` with no spinner and no tooltip). The padding is 8 (the code today has 14 on each side in `NotchButton`).

## Snippet
```qml
UiButton { theme: theme; text: "Forget"; onClicked: forget() }
UiButton { theme: theme; text: "Save"; main: true; dense: false }
```
