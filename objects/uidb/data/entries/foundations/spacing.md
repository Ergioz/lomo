---
id = "spacing"
name = "Spacing"
tier = "foundations"
status = "adopted"
tokens = ["space.3", "space.4", "space.6", "space.8", "space.12", "space.16", "space.24"]
specimen = "SpacingScale"
grounds = ["bg"]
---
# Spacing: the seven distances allowed for any padding, margin or gap, one list for windows and the notch (adopted 2026-12-21, list A of the spacing research).

Every padding, margin and gap in the interface is one of seven values: 3, 4, 6, 8, 12, 16 and 24 pixels. The same list serves windows and the notch panels. Each step is 1.33 or 1.5 times the previous one (the series 2^n and 1.5 x 2^n), so any two steps are easy to tell apart and the choice between them is never arbitrary. The list holds every padding the radius rule needs (research: `data/research/spacing.md`, rounds 1 to 4).

## Follows
- Corner radius: the paddings of the concentric chain (well and track 3, card 4 or 6, block 8, notch margin 12) are steps of this list, and the two entries must change together.

## Imposes
- Only these seven values. 1, 2, 5, 7, 9, 10 and 14 never appear as a padding, margin or gap: use the nearest step.
- The same list in windows and in the notch; a root may use a different step for the same role (window card padding 4, notch card padding 6), as the radius rule requires.
- Decided roles: well and track padding 3; card padding 4 in a window and 6 in the notch; block inset 8 in a window; notch panel margin 12; gap between the blocks of a window and the padding of the window body 6; gap between the sections of a notch page card 6 and between the groups inside one section 12 (entry `surfaces`).
- Provisional roles (assigned from what the code does today, to confirm): gap between rows and between items of a row 4; gap between tiles 6; gap between cards 8 and between sections 12 or 16 outside a notch page card; panel edge and large separations 24.
- The gap between blocks (6) is smaller than the inset inside a block (8): this is deliberate, the user chose it over the proximity rule after comparing 4, 6, 8, 10 and 12.
- A new step must keep every step between 1.33 and 1.5 times its smaller neighbour; a value that is not a step is a bug, not a new step.
- Heights of rows and controls, line widths and borders are not spacing: they have their own entries (size scale, borders).

## Drift
- The notch keeps a few values off the list as reserved widths (margins of 28, 32, 44 beside a button) and small offsets inside widgets.
- Window bodies, Obsidian, Thunar and LibreWolf paddings were not migrated.
- The roles for buttons and rows (more horizontal than vertical padding) are not decided.

## Snippet
```qml
// allowed: 3  4  6  8  12  16  24
Column { spacing: 4 }                 // rows of a list
Row { x: 6; y: 6; spacing: 6 }        // notch card padding, gap between tiles
```
