# Research: separating mouse hover from keyboard focus using a `2px` `accent` line on every component (withdrawal of "same look for mouse and keyboard" in `interaction-states.md`, living document).

## Round 1 (2026-12-23): withdrawal, systems, placement candidates

### What changed

On 2026-12-23, after adopting `content-card` (tone only, no `1.5px` ring), the user asked to revisit `interaction-states.md`: **differentiate mouse hover from keyboard focus by adding a `2px` `accent` line on keyboard focus for every component** (mouse hover stays `softHover` tone only).

### What the systems say (WCAG 2.2, Material 3, Fluent 2, Atlassian)

- **Separate `:hover` vs `:focus-visible`**: hover is exploration (the pointer is already visible, WCAG does not require 3:1); keyboard focus has no cursor and MUST be unmistakably visible (**WCAG 2.4.7**, **1.4.11 >= 3:1**).
- **Material 3**: hover is a subtle state layer; keyboard focus is a distinct, high-contrast indicator.
- **Fluent 2 & Atlassian**: explicitly isolate hover background tokens from keyboard focus tokens so mouse users do not see persistent focus markers.
- **Note on `tab`**: the selected tab already uses a `2px` bottom `accent` line, so `tab` needs extra care if keyboard focus also uses a bottom line (e.g. a thicker/different bar or left edge).

### Candidates for where the keyboard `2px` `accent` line sits on every component

- **A: left on rows/cards, bottom on controls** — `list-row`, `content-card` get a centred `2px` left `accent` bar; `button`, `icon-button`, `tile`, `segment` get a centred `2px` bottom `accent` bar. Matches the axis of navigation (vertical list vs horizontal strip).
- **B: always left edge (`2px` vertical bar)** — one single rule for every component (rows, cards, tiles, buttons, icon buttons, segments). Cost: slightly asymmetric on tiny square `26×26` icon buttons.
- **C: always bottom edge (`2px` horizontal bar)** — one single rule for every component (reads like a caret/underline). Cost: can clash with `tab`'s selected bottom line unless selected vs focused are distinct.

### Not verified in round 1

- Exact `2px` bar lengths across compact (`26px`) vs wide (`180px`+) components (prototyped proportionally).
- Contrast on light palettes and Ember/Forest themes (`accent` is >= 3:1 on Ocean dark).

### Sources

- WCAG 2.2, [2.4.7 Focus Visible](https://www.w3.org/WAI/WCAG22/Understanding/focus-visible), [1.4.11 Non-text Contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast)
- Material 3, [Interaction states](https://m3.material.io/foundations/interaction/states/overview)
- Atlassian Design System, [Focus ring](https://atlassian.design/foundations/focus-ring/)

## Round 2 (2026-12-23): decision, B

The user chose **B**: one single rule across **every** component — **mouse hover** is `softHover` tone only (no line, no outline), and **keyboard focus** is `softHover` + a **`2px` vertical `accent` bar** (`radius: 1`, vertically centred, `height: min(20, max(12, h × 0.48))`, `x: 0`) on the left edge. Updated `foundations/interaction-states.md` (withdrawing the earlier same-look rule and tone-only exceptions), deleted the prototype (`data/prototypes/keyboard-focus-line.md`) and specimen (`qml/prototypes/KeyboardFocusLine.qml`). What it costs: slightly asymmetric on square `26×26` icon buttons; every component gains a distinct, WCAG 2.2-friendly keyboard focus cue with zero perimeter rings.

## Round 3 (2026-12-23): nested focus bars (outer block vs inner element)

Caught by the user on the live notch: when a **container block** (such as the slider card in `Control Center` or `Media › Volume`) and an **inner item** inside it (such as a row or slider) both render the `2px` left `accent` bar, two identical bars stack on the left edge at the same thickness and height.

Web (Material 3, Fluent 2 Tabster, Atlassian FocusRing):
- Systems strongly prefer **one unmistakable focus target at a time** (either the inner focused element alone, or the composite outer container when acting as a single control) rather than rendering two equal-weight indicators.
- When a container wants to show "focus is somewhere inside" (`:focus-within`), it should use a **subordinate visual cue** (subtle surface tone or muted rail), never a duplicate of the active focus marker.

Candidates (real notch block containing `Volume` focused + `Microphone` idle):
- **A: bar on inner focused element only** — the outer block has **no bar** (keeps `softCard` or subtle `softHover`), and only the actual focused inner item shows the `2px` `accent` bar. One clear answer to "where is my keyboard cursor?".
- **B: hierarchy (soft outer rail + crisp inner bar)** — outer block shows a taller, low-opacity `accent` rail (`opacity: 0.35`, `width: 2`, `height: parent.height - 24`), while the focused inner item shows the full-opacity `2px` `accent` bar.
- **C: today (identical `2px` bar on both)** — baseline showing the visual collision.

### Sources for round 3

- MDN, [:focus-within](https://developer.mozilla.org/en-US/docs/Web/CSS/:focus-within) and [:focus-visible](https://developer.mozilla.org/en-US/docs/Web/CSS/:focus-visible)
- Material 3, [Interaction states](https://m3.material.io/foundations/interaction/states/overview)
- Atlassian Design System, [Focus ring](https://atlassian.design/foundations/focus-ring/)

## Round 4 (2026-12-23): decision on nested focus bars, B

The user chose **B**: when keyboard focus is inside a container block, the **outer block** shows a taller, soft `accent` rail (`width: 2`, `height: parent.height - 24`, `radius: 1`, `opacity: 0.35`), while the **inner focused element** keeps the full-opacity (`1.0`) `2px` `accent` bar. Implemented in `UiContentCard.qml` (`focusWithin`), applied to the slider cards in `IslandBatteryControl.qml` and `IslandMediaPanel.qml`, recorded in `foundations/interaction-states.md`, and deleted the closed prototype.
