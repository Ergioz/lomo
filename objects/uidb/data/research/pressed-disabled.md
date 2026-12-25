# Research: the pressed and the disabled states of an atom (button, list row, switch, tab, icon button): what the code does, what the systems say, and the questions to decide one at a time (living document, one section per round).

Feeds the foundation entry `interaction-states` (which today decides hover, keyboard focus and the current item only) and the entries of each atom. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-22): census, systems

### What our code does

- **Pressed** (`objects/uikit/qml/`, `docs/notch-ui-kit.md` "State matrix"): a **scale** on press, a different one per component: 0.98 (tile, card), 0.97 (`NotchButton`), 0.95 (`NotchPill`, `NotchIconBar`), 0.94 (`NotchIconButton`), 0.92 (header buttons, close, back), 0.9 (round transport buttons), 110 to 140 ms `OutCubic`. Nine components, six values; the kit lists 0.98, 0.92 and 0.9. No tone change on press anywhere.
- **Disabled**: an **opacity** on the whole element, again several values: 0.38 (`NotchIconButton`, `NotchIconBar`, kit "buttons"), 0.45 (`NotchPill`, kit "tiles" 0.45); no hover and no click.
- The decided atoms in the database (`UiButton`, `UiListRow`, `UiSwitch`, `UiTabStrip`, `UiNotice`) have **neither** state, and each entry lists them as "not decided". The kit's decision 13 removed gradients, outlines and shadows, so a pressed look can only be a tone, a scale or a movement.

### What the systems say (three searches today, partial)

- **Disabled**: Material draws a disabled element at **38 percent opacity of the enabled one** (Material 2 design-states page; Material 3's buttons and inputs, quoted in a 2026 patch of a toolkit that adopted it). One article gives the Material 3 button as a neutral container at about 10 percent with the label at 38 percent (the container figure conflicts with the 12 percent I remembered and is not verified).
- **WCAG 1.4.3**: text that is part of an **inactive** component (visible but not operable, a disabled control) has **no contrast requirement**; it does not cover read-only fields. The criterion 1.4.1 (colour alone) still applies when disabled and enabled differ only in colour. A W3C list reply calls the exception a bug, and says an enabled control must satisfy the ratio.
- **Pressed**: Material uses a **state layer**, an overlay of the content colour on the container: hover 8 percent, focus 10 or 12, **pressed 10 or 12**, dragged 16 (two revisions of the Flutter token file differ; not verified on the official page). eBay's system adds a state layer above the content of an element with a container. Nothing found for a **scale** on press (our code's choice) in these systems, and nothing on Apple.

### Questions, in the order to prototype (one per prototype)

1. **Disabled**: how dim, and the rule of the whole family (one opacity for every atom, today 0.38 and 0.45).
2. **Pressed**: a tone (a state layer one step above hover), a scale, or both; one value for every atom (today six values).
3. After both: the keyboard (a disabled atom is not focusable, the keys skip it), `busy` for a button, and which atoms get which state (a switch pressed, a row pressed, a tab pressed).

### Not verified

- Official Material 3 state-layer tokens; Apple's and GNOME's pressed and disabled looks; whether a user can tell a disabled muted element from an enabled one at the same dimming (the prototype shows both).
- How a dimmed element looks over a tinted card in light (the prototype is run in both polarities).

### Sources

- Material, [Design states](https://m2.material.io/go/design-states); Flutter, [Material 3 state tokens](https://flutter.googlesource.com/mirrors/flutter/+/a5d5cd7a7bc6b77f438e3bf427b415e8dd915cfb/dev/tools/gen_defaults/data/state.json); eBay, [Interaction states](https://playbook.ebay.com/foundations/interaction-states); Proxmox, [disabled opacity patch](https://lore.proxmox.com/all/20260305112158.220557-1-s.sterz@proxmox.com/t)
- W3C, [Understanding 1.4.3 Contrast (Minimum)](https://www.w3.org/WAI/WCAG21/Understanding/contrast-minimum); W3C WAI list, [inactive components](https://lists.w3.org/Archives/Public/w3c-wai-ig/2018OctDec/0123.html)

## Round 2 (2026-12-22): decision on the disabled look, B, and a rule on the input

The user chose **B**: a disabled atom is drawn at **0.5 opacity**, one value for the whole family (today's 0.38 and 0.45 go). The prototype and its specimen were deleted. The user added a rule on what disabled does: **a disabled thing is neither clickable nor reachable with the keyboard** (the keys skip it). Written into `interaction-states` as the rule of every atom, and put into `UiButton`, `UiListRow`, `UiSwitch` and `UiTabStrip` (a tab with `disabled: true`; `enabled: false` for a whole component), and shown in the specimens (a disabled Remove button, a disabled row, a disabled tab, a disabled switch row). What it costs: 0.5 is a taste against WCAG (the exemption lets it go lower); the tooltip of a disabled icon tab is not shown (no hover); the kit's 0.38 and 0.45 and `NotchIconButton`, `NotchIconBar`, `NotchPill`, tiles change on migration. Open: the pressed state.

## Round 3 (2026-12-22): research for the pressed state

The user asked for the pressed state next (and what the disabled costs do not need a prototype, round 2). One more search today, partial: a Figma resource describes a common pattern of a **darker fill and a slight scale-down (0.98)** for the active state (third party); Material treats pressed as a **state layer** (a colour overlay, small opacities in its examples, only one layer at a time), not a size change; libadwaita's button overhaul defines states as **tints of the content colour**, the active tint stronger than the hover one (default .1, hover .15, active .25 in the 2021 proposal, not verified against the current release); Meta gives no technique. Not found: Apple's and Fluent's pressed rules, and any source for a scale as the only feedback.

Our state: hover is a tone (`softHover` over `softDeep` or the card); pressed is a scale only (six values from 0.98 to 0.9, nine components), no tone. The kit forbids gradients, outlines and shadows (decision 13), and says "hover: no scale jump".

Candidates, on the same atoms (a button, the primary, a list row with its switch, a text tab and an icon tab), each drawn at rest and held pressed, and live under the pointer: **A: a tone** (the content colour `fg` at 10 percent over the hovered tone, like a state layer, no movement); **B: a scale** (0.97 for every atom, no tone change: today's rule made uniform); **C: both** (the 10 percent layer and 0.98); **D: nothing** (the pressed atom keeps its hover look: the click is its own feedback, as on a desktop toolkit). Costs: A needs an overlay per atom (a radius to match) and a layer is nearly invisible on the primary accent button (about 1.2:1 against it); B moves the element and the text with it, which blurs small text at scale 1.25 and shifts the neighbours' alignment by a pixel; C is the heaviest; D tells nothing between mouse-down and the action.

### Not verified in round 3

- Apple's and Fluent's pressed looks; the tone of the layer in the light palettes (the layer there darkens, in dark it lightens); the 10 percent value (a taste; libadwaita and Material differ).

### Sources for round 3

- Material, [Design states](https://m2.material.io/go/design-states); libadwaita, [button overhaul](https://lists.gnome.org/archives/commits-list/2021-June/msg02535.html) and [style classes](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/style-classes.html); GNOME, [buttons HIG](https://developer.gnome.org/hig/patterns/controls/buttons.html); Figma, [button states](https://www.figma.com/resource-library/button-states/)

## Round 4 (2026-12-22): decision on the pressed look, C

The user chose **C**: while the mouse button is held, an atom gets a layer of `fg` at **10 percent** over its fill and is scaled to **0.98**, one rule for every atom (today six scales from 0.98 to 0.9, no tone). The prototype and its specimen were deleted. Written into `interaction-states` and put into `UiButton`, `UiListRow` (so a switch row presses as a whole) and `UiTabStrip` (the tab under the button; 120 ms `OutCubic`). What it costs: it is the heaviest of the four (a layer plus a movement); the layer is nearly invisible on the accent button (the scale carries it); a scale moves the text with it (a pixel at scale 1.25, not looked at on the laptop); the keyboard draws no pressed state; the kit's six values (0.98, 0.97, 0.95, 0.94, 0.92, 0.9) and `NotchTile`, `NotchIconButton`, `NotchIconBar`, `NotchPill`, `NotchPanelHeader` change on migration; the close and new-tab buttons of the tab have no pressed look yet.
