# Research: the list row (an icon well, one line of title, a state at the right, a detail on hover): what is decided, what the code does, and the one open point, the left line of the current row (living document, one section per round).

Feeds the future `list-row` entry and the component `UiListRow`. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-22): what is already decided, what the code does, one open question

### Decided in other entries (the pieces to put together, not to re-decide)

- Height 30, icon well 22 with inset 4, one line of text, never a second line (size-scale entry, rounds 5 to 8 of `size-scale.md`).
- The right edge holds the state that must always be visible: a switch, a notice, a value (entries `size-scale`, `notice`).
- The detail appears only on the hovered or keyboard-focused row, right after the title, after a dot, 10px `fgMuted`; the title keeps its width and the detail is cut first (option B).
- The current item (hover and keyboard share it, one per list) is the `softHover` tone plus a 2px accent line, 14 high, at the left edge, vertically centred (entry `interaction-states`, tab research round 22).
- Radius inside a card: row 4 in windows, 6 in the notch cards of padding 6 (entry `radius`); distances from the spacing list.

### What our code does

`objects/uikit/qml/NotchListRow.qml` (8 users outside the kit): well 26 or 22, height 36 by default (owners set 34 to 42), a second line of 9px detail, the hover is a `softHover` rectangle that sticks out 2px on every side (margins -2, radius 10), focus is a 1.5px accent ring, the trailing slot is a `Row` with spacing 8. Drift against the decisions: height, well, second line, hover geometry, focus marker, `softHover` bleeding out of the row.

### What is not decided

1. **The left line**: the entry says "2px accent line, 14 high, at the left edge" and nothing more. Where exactly (on the row's edge, inside the tone, or outside it), its ends (square or round) and its gap to the well are not stated. The well starts at x = 4, so a bar at x = 0 to 2 leaves a gap of 2, a bar at x = 2 to 4 touches the well. This is the first prototype.
2. Rows with no well (text only), rows that are not clickable, the pressed and disabled states, a row that is also selected (a chosen item in a picker) and not only current: later questions, one prototype each.

### What the systems say (two searches today, partial)

- Systems split between a **background highlight** (Apple's list focus is an accent background, Material's selected list item a filled container, Carbon asks that a selected row keep its background) and a **leading bar** (found in branded and custom components: a 5px brand left border in one design system, a subtle left bar over the selected background in a Material-style library).
- **Fluent**: the NavigationView selection indicator is a short vertical bar that marks the active page; a Telerik sample of it uses a rounded corner (radius 2), a narrow width (3) and half the item's height, so an inset bar with round ends, not a full-height edge. That is one implementation, not the Fluent spec.
- Nothing found on 2px against 3px, on whether the bar sits inside or outside the tone, or on the gap to the icon.

### Not verified

- Fluent's own numbers for the indicator (width, height, offset).
- Any source on a bar outside the row, in the card's padding.
- How a 2px bar renders at scale 1.25 (tab research round 23 says a snapped 1px line is the safe case; 2px at 1.25 is 2.5 device pixels).

### Sources

- Apple, [Focus and selection](https://developer.apple.com/design/human-interface-guidelines/focus-and-selection); Carbon, [structured list selection needs a persistent background](https://lightrun.com/answers/carbon-design-system-carbon-structured-list-selection-variant-needs-peristent-background-for-selected-state); Material Angular, [list styling](https://material.angular.io/components/list/styling); GNOME, [List styles](https://wiki.gnome.org/Design/Whiteboards/ListStyles)
- Fluent 2, [Nav usage](https://fluent2.microsoft.design/components/web/react/core/nav/usage); Telerik, [customize the NavigationView selection indicator](https://docs.telerik.com/devtools/maui/knowledge-base/customize-selection-indicator-color-navigationview)

### Questions for the next round

- Which of the four left lines of the prototype, or none of them.
- Then: the row without a well, selected against current, pressed and disabled.

## Round 2 (2026-12-22): decision, B

The user chose **B** on the prototype `list-row-line`: the line of the current row is **2px wide, 14 high, with round ends (radius 1), on the left edge of the row (x 0 to 2)**, 2px from the icon well. The prototype and its specimen were deleted. Written as the entry `atoms/list-row.md`, the component `UiListRow` and the specimen `ListRows`. Cost: the line sits on the very edge of the tone, so the row's radius (4) and the line meet at the corner; the 2px gap to the well is the smallest of the candidates that keep the well clear. Not measured: light palettes and scale 1.25.

## Round 3 (2026-12-22): the row with no well, research

Questions left for the row: (1) the **row with no well**: where its title starts; (2) the **row that is selected as well as current** (a picker); each its own prototype. Today `UiListRow` always draws the well (22 at x 4) and starts the title at 34; a row with no icon in the code (the picker rows of the audio lists, the clock sub-view rows, the Thunar and Obsidian text rows) starts its text at the inset of its card, 8 to 12, so a list that mixes both has titles on two vertical lines.

Research (one search today): **Material** keeps a keyline: the text of an item without a leading icon is aligned with the items that have one (MUI's `inset` prop; the Material 2 spec puts the text at 72dp whether or not there is an icon, the icon-to-text gap fixed, "aligning a list with icons with a list without icons" as the stated goal); the keyline guidance is generic, "align all items to a vertical guide, the left edge of the text or the centre of the icons"; **eBay** says the opposite, that items with and without a leading icon should not be mixed in a group; the practical reading of the search is to reserve the icon column in icon-less rows or to put them in separate groups. Not found: Apple's and GNOME's rule.

Candidates, on a mixed list (two rows with a well, two without) and a plain list (no well at all), the same current row marked: **A: 8 always** (the title starts at the card's padding 8, no matter what its neighbours have); **B: 34 always** (the title starts where it does after a well, the gutter stays empty: the keyline); **C: adaptive** (8 in a list that has no wells, 34 as soon as any row of the list has one: the owner sets `titleX`). Costs: A puts two title lines in a mixed list; B wastes 26px at the left of a plain list and the left line of the current row sits far from the text; C needs the owner to know whether its list mixes (a property and a rule), and a row changing from 8 to 34 when an icon appears would jump.

### Not verified in round 3

- Apple's and GNOME's rule; where the left line of the current row (x 0 to 2) sits against a title at 8 (6px gap) against 34 (32px).

### Sources for round 3

- Material, [Lists](https://m1.material.io/components/lists.html); MUI, [Lists](https://mui.com/demos/lists/); Uxcel, [keyline alignment](https://app.uxcel.com/lessons/lists-best-practices-814/keyline-alignment-3795); eBay, [list row](https://playbook.ebay.com/design-system/components/list-row)

## Round 4 (2026-12-22): the user's remarks on the prototype; it is narrowed to one question

The user did not understand why the prototype drew a second list under the first (three text rows, Default, Speakers, Headphones), and objected to mixing the question of one row with a component that is a list of elements (the audio picker). They are right: the second list was a list made only of text rows, which is a different pattern (a picker or a menu) with its own questions, the main one being what is current and what is selected (the next open question of the row), and the rule of one question per prototype was broken. The candidate "C: adaptive" (8 in a list without wells, 34 in a mixed one) only made sense for that second list, so it goes too. The prototype now has **one list**, a mixed one, and two candidates: **A** the title starts at 8; **B** it starts at 34, on the line of the titles of the rows with a well. The all-text list (picker, menu) is queued as its own element.

## Round 5 (2026-12-22): the user asked whether the rows can simply get an icon

Undecided between A and B, the user asked whether B could be given icons anyway. Yes, and it is a better answer than either: **C: every row of a list has a well** (a neutral icon where no natural one exists), so a mixed list does not exist; and **D: the icon without the tile behind it**. This also follows the source that says to keep items with and without a leading icon out of the same group (eBay), and the keyline of Material: with a well on every row the titles line up on their own, at 34. Costs: C asks for an icon for every row, and a neutral one for a row that has none is an invented meaning (the two rows here have natural icons, a router and a headset); D saves the tile but the column of tiles breaks, and the bare glyph has lower contrast than the tile. The rows of text only (a picker, a menu) stay a separate component. Candidates A to D are in the prototype now.

## Round 6 (2026-12-22): decision, every row has a well with an icon; the prototype is dropped

The user said that every list row that has a well has an icon, and the census (round 5 and the code: the four users of `NotchListRow` outside the kit all give an icon) shows that a mixed list does not exist in the shell. So the question of round 3 (where the title of a row without a well starts) had no case behind it, and the prototype `list-row-no-well`, its specimen and the properties added only for it (`well`, `tile`, `titleX`) were deleted. The rule that replaces it, written into the entry `list-row`: a row always has its well and a well always holds an icon; a list made only of text rows (the audio picker, a menu) is another component, queued with the question of what is current and what is selected. What it costs: a row whose content has no natural icon needs a neutral one (not met in the code today). The mistake was the author's: the prototype answered a question nobody had.

## Round 7 (2026-12-22): a correction to round 6

Round 6 said that the audio picker is a list of text rows and another component. The code says otherwise (`NotchControlAudioList`, research `text-list.md` round 1): the picker rows have an icon, the selected one a check. A picker row is a list row with one extra state, selected; the one open question is how the selected row looks next to the current one, now the prototype `list-selected`. The rule of round 6 (a row always has a well with an icon) stands; only the claim that the picker is a text-only list was wrong.

## Round 8 (2026-12-22): active rows have an accent icon

The user asked that the rows that are active, like the Wi-Fi row (a thing that is on), have the **colour on the icon** too, and noted that this is a different kind of state from the selected row of a choose-one list. Added without a prototype (the user named the look: the icon in accent): `active: true` on `UiListRow` turns the icon accent, nothing else changes. It matches what the kit's `NotchListRow` already does with its `active` ("the glyph turns accent: a switched-on rule"), now stated in the entry. What it costs: the accent icon of an active row and the accent tile of a selected row are close looks for two different states; they stay apart by the tile, the weight and the check, but a list that is both a choose-one list and a list of switches would need a look at it (not met in the code).
