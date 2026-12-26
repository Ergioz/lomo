---
id = "surfaces"
name = "Surface levels"
tier = "foundations"
status = "adopted"
tokens = ["color.bg", "color.softCard", "color.softHover", "radius.card"]
specimen = "Surfaces"
grounds = ["bg"]
---
# Surface levels and page structure: a panel page is one card (`softCard`) holding the title, the view switch and recessed sections (`bg`), one per group of content (adopted 2026-12-26, structure C of page-structure and option B of sheet-sections, research containers.md).

Three surfaces: the panel, the one card of the page, and the sections cut into the card. The current item is a tone on top of them, not a level.

## Follows
- Corner radius: card 12, padding 6, section 6.
- Interaction states: the current item (pointer or keys) is the `softHover` tone.

## Imposes
- One card per page, the title inside it. No second card beside it.
- Directly on the card: the title and its navigation, the view switch, the page's search and actions.
- Every group of content is a section: a `bg` fill, radius 6, padding 6. Loose content (text, readouts, metrics) keeps 6 more of its own, so 12 from the section's edge; rows carry their own inset.
- A section tells a group apart by its tone (1.14 on the card in dark, 1.10 in light): no line, no outline, no label needed for that.
- No section inside a section, and no block with a resting fill inside one. Controls (button, field, segmented track, icon well, bar, tile) keep the fill of their own entry.

## Drift
- Not migrated: every panel still draws several cards on the panel, with the title outside them.
- The current item inside a section is not looked at: `softHover` on `bg` is 1.27 in dark and 1.04 in light.
- `content-card` (sibling cards, 6 apart) and the padding of the `radius` entry were decided for cards on the panel: a section takes their place.

## Snippet
```qml
Rectangle {            // the page's card
    radius: 12; color: theme.softCard
    // title, view switch, then one per group, 6 from the card's edge:
    Rectangle { x: 6; radius: 6; color: theme.bg }
}
```
