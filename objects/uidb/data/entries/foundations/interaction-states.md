---
id = "interaction-states"
name = "Interaction states"
tier = "foundations"
status = "adopted"
tokens = ["state.current", "state.selected"]
specimen = "InteractionStates"
grounds = ["softCard"]
---
# Interaction states: mouse hover is a soft tone (`softHover`); keyboard focus adds a `2px` `accent` bar on the left edge of every component (decided 2026-12-23, option B of the keyboard-focus-line prototype; replaces the earlier "same look for mouse and keyboard").

An interface has one current item at a time: the one under the pointer, or the one the keys are on. Both inputs move the same item (the pointer only when it actually moves) and the item looks the same for both, so mixing mouse and keyboard never shows two different highlights. Because a keyboard user relies on it to know where they are, the look must be a clear change: at least 3:1 against what surrounds it (WCAG 1.4.11), which a soft tone alone never reaches (measured 1.12:1 for `softHover` on `softCard`, Ocean dark). A tone is therefore never the only marker: it comes with an accent line.

## Follows
- Spacing and size scale for the lines' placement; the accent colour of the theme.

## Imposes
- **Mouse hover** and **keyboard focus** are distinct (decided 2026-12-23, option B of the keyboard-focus-line prototype, research `keyboard-focus-line.md`):
  - **Hover (pointer)**: `softHover` tone only, no line, no outline. Exception (2026-12-26, entry `surfaces`): a row in a section of the page card also shows the bar under the pointer.
  - **Keyboard focus**: `softHover` tone **plus a `2px` vertical `accent` bar** (`radius: 1`, vertically centred, on the left edge `x: 0`) on **every** component (`list-row`, `button`, `icon-button`, `segmented-control`, `tile`, `content-card`). On rounded cards (`content-card`, `radius: 12`), the bar spans the full straight left edge: `height: Math.max(12, parent.height - 24)`. On compact rows/controls (`height <= 38`), `height: min(20, max(12, h × 0.48))`.
  - **Keyboard focus visibility (`:focus-visible` rule, decided 2026-12-24)**: opening a panel or window with the pointer shows **no** keyboard focus bar (`focusIndex = -1`). The bar appears only on the first keyboard navigation press (arrow keys or `Tab`), landing cleanly on the first item (`0`), and disappears again as soon as the pointer moves (`> 1px`) or clicks.
- **No `1.5px` perimeter focus ring anywhere** (withdrawn in favor of the single left-edge `2px` `accent` bar).
- **Nested focus hierarchy** (decided 2026-12-23, option B of the nested-focus-bar prototype): when keyboard focus sits on an element **inside** a container block, the **outer block** draws the full-height soft `accent` rail (`width: 2`, `height: Math.max(12, parent.height - 24)`, `radius: 1`, `opacity: 0.35`) to show focus-within, and the **inner focused element** keeps the crisp full-opacity (`1.0`) `2px` `accent` bar.
- Pressed (chosen 2026-12-22, option C of the pressed prototype; one rule for every atom): while the mouse button is held on an atom it gets a layer of `fg` at 10 percent over its fill (under its content, with the atom's radius) and is scaled to 0.98, in 120 ms `OutCubic`; it goes back on release or when the pointer leaves. A disabled atom has no pressed state. The layer is nearly invisible on a filled accent button (the scale carries it there). The keys do not draw a pressed state (Enter and Space act at once).
- Disabled (chosen 2026-12-22, option B of the disabled prototype; one rule for every atom): the whole element at 0.5 opacity, no hover and no current marker, no click, and not reachable with the keyboard (the keys skip it). In QML: `enabled: false` on the component. A disabled tab, button, row or switch looks the same; it is not removed from the layout. WCAG 1.4.3 exempts an inactive control from the contrast minimum, so 0.5 is a taste; the state is told by the dimming and by having no response (never by colour alone: a disabled atom also does nothing).

## Drift
- Atoms that today have a different look for hover and for focus, or a tone only, and so break this rule: list row and picker row (tone hover, 1.5px accent ring on focus), tile, the segments of the icon bar, the Obsidian and Thunar rows. The segmented control and the button are settled with the tone-only exception above. The tab has it by design (the entry `tab`). Each needs a marker in the line language, decided per atom.
- The kit (`docs/notch-ui-kit.md`) says "focus by the 1.5px accent ring" (decision 13) and "hover and keyboard share one selection": the second part stays, the first is replaced.
- Decided: the 1px line is drawn in logical pixels (tab research round 24). Not decided: the other sample themes and the light palettes (contrast not measured).

## Snippet
```qml
// the current item, same for mouse and keys (a row)
Rectangle { height: 30; color: current ? theme.softHover : "transparent"
    Rectangle { visible: current; width: 2; height: 14; radius: 1; color: theme.accent; anchors.verticalCenter: parent.verticalCenter } }
```
