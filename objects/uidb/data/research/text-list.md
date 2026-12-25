# Research: a list in which the user chooses one item (the audio output, the microphone, the media player): how the chosen row is told from the row the pointer or the keys are on (living document, one section per round).

Feeds a future entry for the choose-one list, which is the list row (entry `list-row`) plus one state: selected. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-22): what the code does, the question, the sources

### What the code does

`objects/uikit/qml/NotchControlAudioList.qml`, the picker of the Audio Output and Microphone Input drill-downs and of the media players (4 uses): a card with rows 34 high on a 38 pitch, padding 6, row radius 10. Each row has an **icon with no well** (the device icon, 14) and a title; the **selected row** (the default device) has a **`softAccent` fill, a `check` glyph in accent in place of the device icon, and a semibold title**; hover is `softHover`; keyboard focus is a 1.5px accent ring. The kit doc (picker list) says the same. So the picker row is a list row with an icon, not a text-only row: the text-only list I wrote about in the queue does not exist in this code, and the question is only the **selected state** of a list row.

With the decisions already taken (entries `list-row` and `interaction-states`), a row has a well with an icon, the current row (pointer or keys, one look) is the `softHover` tone plus a 2px accent line on the left, and there is no ring. The selected row needs a look that **coexists with the current one**: the selected row can be current (the pointer is on it) or not, and another row can be current while this one stays selected.

### What the systems say (one search today, partial)

- A single-select item is told by a **checkmark** (a design system's spec, Material's single-select list), with the hover background on top; Android TV's guidance says not to rely on the background colour alone; Material adds a checkmark so the selection is colour and mark.
- **Placement is not settled**: macOS's native picker puts the checkmark to the left of the selected option, the ARIA practices single-select example puts it to the right (an open-ui discussion). The same discussion says a checkmark confirms the choice without a strong selected background, and that a background can have unexpected results.
- **SAP Fiori** keeps the background highlighted on the selected item and adds a focus border instead of a checkmark.
- Not found: GNOME's combo row, iOS's trailing checkmark, macOS menus.

### The question (one prototype)

How the **selected** row looks, in two situations: the pointer is on another row; the pointer is on the selected row itself. Candidates, all on the row of the entry `list-row` (30 high, well 22): **A: today's picker** (a `softAccent` fill on the row, the check in the well in place of the icon, a semibold title); **B: a check at the right edge** (the state place of the row), nothing else changes; **C: the well turns accent** (a `softAccent` well, the icon in accent, a semibold title; no fill on the row, no check); **D: a check at the right edge and a semibold title**. Costs: A is a second large tone next to the current row's tone (two tones to tell apart, 1.1:1 and 1.4:1 against the card), and the icon is lost when selected; B keeps the icon but the check can be missed at the far right; C is told by colour alone (the title weight helps) and has no check; D is B plus a weight change, so a row changes width when selected.

### Not verified

- Apple's, GNOME's and iOS's rules; contrast of `softAccent` on `softCard` in the light palettes; the look with the current row's left line on a selected row.

### Sources

- Open UI, [checkmark placement in the select picker](https://github.com/openui/open-ui/issues/863); SAP Fiori, [standard list item](https://www.sap.com/design-system/fiori-design-web/v1-139/ui-elements/standard-list-item/usage); Android TV, [lists](https://developer.android.com/design/ui/tv/guides/components/lists); Material, [lists: controls](https://m1.material.io/components/lists-controls.html); ICE Mortgage Technology, [single select list item](https://developer.icemortgagetechnology.com/designsystem/reference/composable-single-select-list-item)

## Round 2 (2026-12-22): decision, a mix of C and D

The user chose **a mix of C and D**: the selected row has the **well turned accent** (a `softAccent` tile, the icon in accent), a **semibold title** and a **check in accent at the right edge**. No fill on the row (today's `softAccent` row fill goes) and the icon is kept (it no longer turns into a check). The prototype `list-selected` and its specimen were deleted. Written into the entry `list-row` (the selected state), the component (`selected: true`; the four temporary knobs were removed), and the specimen (a short audio list with a selected row, the pointer on another one). The user named a combination that was not drawn; it is built here without a prototype of its own, so the look is theirs to confirm or to revise. What it costs: three signals on one row (tile, weight, check) where one would tell it; the check sits at the far right after the row's state, so a row with a state and a check has both (the state then moves left of the check); the selected row's well and the current row's left line are two accents on one row when the pointer is on it. The kit's picker (`NotchControlAudioList`: a `softAccent` row fill, check in the well, ring on focus) and the kit doc line change on migration.
