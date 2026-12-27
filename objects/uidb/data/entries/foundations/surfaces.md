---
id = "surfaces"
name = "Surface levels"
tier = "foundations"
status = "adopted"
tokens = ["color.bg", "color.softCard", "color.sectionFill", "color.sectionCurrent", "radius.card"]
specimen = "Surfaces"
grounds = ["bg"]
---
# Surface levels and page structure: a panel page is one card (`softCard`) holding the title, the view switch and recessed sections (`sectionFill`), one per group of content (adopted 2026-12-26, structure C of page-structure option B of sheet-sections and a mix of C and D of section-hover, research containers.md).

Three surfaces: the panel, the one card of the page, and the sections cut into the card. The current item is a tone and a bar on top of them, not a level.

## Follows
- Corner radius: card 12, padding 6, section 6.
- Interaction states: the 2px `accent` bar, for the keys only.

## Imposes
- One card per page, the title inside it. No second card beside it.
- Directly on the card: the title with back and close (entry `panel-header`), the view switch as folder tabs (entry `tab`), the page's search and actions. The main tabs are a rail at the left of the card (entry `panel-header`).
- Under folder tabs there is one section, joined to the selected tab: what the tabs switch is one thing, and its groups are told apart by space (chosen with folder tabs, 2026-12-26). The rule below holds on pages without view tabs.
- Every group of content is a section: a `theme.sectionFill` fill (the panel tone in dark, `softDeep` in light), radius 6, padding 6. Loose content (text, readouts, metrics) keeps 6 more of its own, so 12 from the section's edge; rows carry their own inset.
- Sections, and blocks side by side, are 6 apart, the same as their distance from the card's edge (2026-12-26, option A of the captures, over 8 and 12).
- Inside a section the groups are 12 apart and the parts of one group 4 or 8 (2026-12-26, option A of the captures).
- A section tells a group apart by its tone (1.14 on the card in dark, 1.23 in light): no line, no outline, no label needed for that.
- The current row of a section is `theme.sectionCurrent` (`softHover` in dark, 1.27 on the section; white in light, 1.23) for the pointer and for the keys; the keys add the 2px `accent` bar.
- No section inside a section, and no block with a resting fill inside one. Controls (button, field, segmented track, icon well, bar, tile) keep the fill of their own entry.
- In light a section is `softDeep`, the usual control fill: a control inside a section is filled `softCard` (white) instead (`theme.controlFill(item)`, chosen 2026-12-26, option A of the captures on Weather). A section is `UiSection`.
- The current row is white in light too, so a control on it keeps `softDeep`: the row says so with `uiCurrent: true` (2026-12-26, option A of the captures on Services).
- A white control under the pointer or the keys takes `theme.hoverFill(item)`, which is `sectionActive` in a light section and `softHover` elsewhere (2026-12-26, option A of the white-control captures).
- A row or a cell inside a section takes the same current tone under the pointer (`theme.currentFill(item)`); a small control on the current row hovers in `softDeep` (2026-12-26, option A of the hover captures).
- A whole section that is current (the Today hero and month, the Monitor cards, the Power tiles, the Media volume, the Network address, the saved themes) takes `theme.sectionActive`: `softHover` in dark, `softDeep` darkened by 6 percent `fg` in light, where white would merge it with the card (2026-12-26, option A of the captures). The bar stays.

App windows (chosen 2026-12-27, option B of the captures on LibreWolf, research `window-surfaces.md`): the same structure on the terminal's tone, `n_window`. Dark: body `window`; block `window` + 7% `fg`; section back to `window`; current `window` + 14% `fg`; control at rest `window` + 4% `fg`. Light: body `window`; block white; section `window` + 55% white; current white; control `window` + 30% white.

In light, what floats over a page (the browser's bar card with its suggestions) takes `window`, with field and section `window` + 55% white: a white card is lost on a white page, and no outline or shadow is allowed (2026-12-27, option A of the captures).

## Drift
- Of the app windows only LibreWolf's frame follows them (`--w-*` in `userChrome.css`); its menus and panels, Obsidian and Thunar still use the `--n-block` / `--n-card` / `--n-well` levels.
- Every notch panel is migrated: Weather first, then the Control Center, Clock, Media and Theme (2026-12-26).
- A control gets the white fill only inside a `UiSection` (or an item with `uiSection: true`); the empty track of a bar (progress, range, slider) follows the same rule (`theme.trackFill(item)`).
- `content-card` (sibling cards, 6 apart) and the padding of the `radius` entry were decided for cards on the panel: a section takes their place.
- None for the rows: the pointer gives a tone only, the bar is for the keys (2026-12-27, the user's correction after trying it on the real panels, replaces the bar under the pointer).

## Snippet
```qml
Rectangle {            // the page's card
    radius: 12; color: theme.softCard
    // title, view switch, then one per group, 6 from the card's edge:
    UiSection { x: 6; theme: theme }
}
```
