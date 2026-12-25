# Research: the size scale (heights of rows and controls), what the code uses, what the systems say, and how heights can follow from the spacing list (living document, one section per round).

Feeds the future `size-scale` entry. Nothing here is a rule until the user adopts it in an entry. Spacing (3, 4, 6, 8, 12, 16, 24) and radius are already decided: this element derives from them. Line widths and borders are not part of it.

## Round 1 (2026-12-22): census, systems, a derivation from the spacing list

### What our code uses (census of `objects/**/*.qml` and the two CSS files)

Counts of `height`, `implicitHeight`, `preferredHeight` values between 20 and 48 in QML (183 uses):

| Height | Uses | Where it is the main value |
| --- | --- | --- |
| 26 | 40 | icon wells, Wi-Fi and Night rows, process and service rows, month grid days, Thunar entry |
| 30 | 20 | panel header items, tiles, Obsidian tabs and header items, Thunar toolbar and sidebar rows |
| 22 | 18 | dense rows, tooltip, disk monitor, Thunar status bar |
| 28 | 18 | VPN rows, Night rows, slim slider, day list rows |
| 32 | 14 | buttons, segmented control, Studio, VPN, most Obsidian controls (CSS) |
| 34 | 13 | picker rows, sidebar rows, VPN, services |
| 24 | 12 | Wi-Fi, month arrows, glyph, calendar |
| 36 | 10 | Wi-Fi, network, panel header, list row |
| 40 | 10 | clock sub-views rows, process rows |
| 38 | 6 | text field, icon bar, notch bar (`restHeight`), greeter |

CSS: Obsidian uses 32 for most controls (about 20 rules), 30 for tabs and header items, 38 for the icon bar and the text field, 46 for header rows, 26 and 22 for small ones. Thunar uses `min-height` 30 for toolbar, tabs and sidebar rows, 26 and 22 for small ones.

Reading: **ten distinct heights between 22 and 40**, none dominant but 26 and 30 lead. The kit documents 26 (icon well), 30 (large well, tabs, header items), 32 (button, segmented control, icon button), 34 (picker row), 38 (icon bar), 46 (header row), 22 (tooltip, hint footer, 28 in dense cards, 36 to 42 for list rows). Pairs 26/28, 30/32/34 and 34/36 are 2 apart, so a person cannot tell them, which is the problem the spacing list solved for gaps.

### Heights follow from spacing: height = content + 2 x inset

The spacing list gives the allowed insets (3, 4, 6, 8, 12). With a content height of 14 (an 11px text line or the 14px icon, `icon.medium`), the heights that come out are:

| Inset | Height | Where it already exists |
| --- | --- | --- |
| 4 | 22 | tooltip, dense rows, Thunar status bar |
| 6 | 26 | icon well, most rows (40 uses), notch card padding 6 |
| 8 | 30 | header items, tabs, large well, window block inset 8 |
| 12 | 38 | text field, icon bar, notch bar, notch margin 12 |
| 3 | 20 | track and well interior |

32, 34, 36 and 28 have no inset on the list: 32 = 14 + 2 x 9, 34 = 14 + 2 x 10, 28 = 14 + 2 x 7, 36 = 14 + 2 x 11. The odd insets 7, 9 and 10 are exactly the ones the spacing decision removed (24 margins of 9, 38 of 10), so the height drift and the margin drift are the same drift.

### What the systems say

| System | Heights | Status |
| --- | --- | --- |
| Material | 48dp is the touch target default, a 40dp element can keep a 48dp target; denser layouts are opt-in because they do not meet the accessibility floor; list rows 48 (dense 40) in Material 2, 56 and 72 in a third-party Material 3 library | density page found; M3 list heights not confirmed in the official spec |
| WCAG 2.2 (2.5.8) | pointer targets at least 24 x 24 CSS pixels, or an offset of 24 to every neighbour; inline targets and targets with an equivalent control are exempt | official Understanding page |
| libadwaita | the 1.2 stylesheet has `min-height: 24px; padding: 5px 10px` for buttons; toolbar buttons get vertical margins so they do not span the bar | old version, to check against the current stylesheet |
| Fluent 2 | three sizes small, medium, large (`@fluentui/react-button`); the pixels (24, 32, 40 from memory) were not confirmed | pixels not verified |

Principles that came out:

1. **A short list of named sizes** (small, medium, large), not a continuum: Fluent, Spectrum (four) and Evergreen all define a few presets.
2. **Heights are multiples of the grid and stay clear of the touch floor**: 24 is the WCAG minimum for a pointer target; below it a row needs neighbours at least 24 away (the exception), which a dense list of 22px rows does not have.
3. **Derived, not free**: here the content and the inset steps fix the height (above), so the list cannot hold 28 or 34 without a 7 or a 10.

### Candidates (to prototype, none chosen)

Ratio is each step divided by the previous one. "Uses" counts the 183 QML heights that already sit on the list.

| List | Steps | Principle | Uses already on it | Cost |
| --- | --- | --- | --- | --- |
| D (derived) | 22, 26, 30, 38 | content 14 + 2 x inset 4, 6, 8, 12 | 84 | 32, 34, 28, 36, 24, 40 move (about 99 uses); every Obsidian 32 control becomes 30; the button and the segmented control go 32 to 30 or 38; 22 is under the 24 floor |
| E (grid 4) | 24, 28, 32, 36, 40 | multiples of 4 | 64 | 26 (40 uses) moves, the icon well changes, 30 and 34 move; ratios 1.17 and 1.14 are hard to tell apart |
| F (three sizes) | 24, 32, 40 | small, medium, large, x1.33 and x1.25 | 36 | the most moves (about 147); 24 meets the WCAG floor; icon well 26 becomes 24 or 32 |
| G (current leaders) | 22, 26, 30, 34, 38 | what the code does most, every 4 | 97 | 28, 32, 36, 40, 24 move; 34 needs an inset of 10, which the spacing list forbids |

D is the only list the spacing decision implies. Its open costs are the 22 (below the floor) and the missing middle between 30 and 38 (a 34 exists in 13 places, the picker row).

### Questions for the next round

- Is 22 allowed for a clickable element, or only for non-clickable ones (tooltip, status bar, labels)? Clickable dense rows would use 26 as the floor (it also holds the 24).
- Should the size scale follow the spacing rule (a height must equal content + 2 steps), or be free? That rule is what makes 32 and 34 drift.
- One list for the window and the notch, or two roots as for the radius?
- Heights of rows that hold two lines (title and detail) and of media heroes are not in this list: separate role "tall row", to measure.

### Not verified in round 1

- Fluent 2 pixel values of the three sizes; Material 3 official list heights; the current libadwaita stylesheet heights; Apple HIG control heights (macOS regular, small, mini: 22, 19, 16 from memory only).
- Whether the icon size (14) and the text line (11px, line about 14) are the right content height for every control; icons of 12 and 16 exist.

## Sources

- W3C, [Understanding SC 2.5.8 Target Size (Minimum)](https://www.w3.org/WAI/WCAG22/understanding/target-size-minimum.html)
- Material, [Applying density](https://material.io/design/layout/applying-density.html), [Lists (Material 1)](https://m1.material.io/components/lists.html)
- libadwaita, [Style classes](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/style-classes.html), [1.2.2 base.css](https://sources.debian.org/data/main/liba/libadwaita-1/1.2.2-1/src/stylesheet/base.css)
- Fluent UI, [react-button types](https://cdn.jsdelivr.net/npm/@fluentui/react-button@9.3.75/dist/index.d.ts)

## Round 2 (2026-12-22): decision, list D

The user chose **D**: 22, 26, 30, 38 (height = 14 + 2 x a spacing step 4, 6, 8, 12), after seeing five candidates on a real-size file-manager window. The prototype and its specimen were deleted. The user also asked whether this work is for Thunar or for the UI in general: it is for the UI in general. The scale is a foundation for the atoms (button, icon button, segmented control, tab, list row, text field, switch, chip, tile); Thunar only served as the window to draw them in. Assigning one of the four sizes to each atom comes next, before any Thunar element.

Readings of the open questions, not confirmed one by one (say so and the entry changes): 22 only for elements that are not clicked, a clickable element at least 26; a height must follow content + 2 x a spacing step (that is what D is); one list for windows and the notch; rows with two lines of text and media heroes are a separate "tall row" role, not decided.

What the choice costs: 99 of 183 QML height uses move (28, 32, 34, 24, 36, 40, 20, 42, 44, 46), every Obsidian control of 32 becomes 30 (or 38), buttons, segmented control and icon button go from 32 to 30, the picker row from 34 to 30, list rows of 36 to 42 to 30 or 38.

## Round 3 (2026-12-22): the atoms against the scale 22, 26, 30, 38

Census of the shared atoms of `objects/uikit/qml/` (height today, what D asks, what follows). Inner means the element inside it: a track or a row holds a well, a segment or a button, and the inner height is the outer one minus twice the inset.

| Atom | Height today | Under D | Note |
| --- | --- | --- | --- |
| NotchButton | 32, radius 10 | 30 (medium) | content 13 icon or 11 text; the only change is 32 to 30 |
| NotchIconButton | `size` 24, 26, 30 or 32 | 30 default, 26 dense | 24 becomes 26, 32 becomes 30 |
| NotchTextField | 38 | 38 (large) | already on the scale |
| NotchIconBar | 38 track, segments 32 (inset 3) | 38 | on the scale; its segments 32 are inner |
| NotchSegmentedControl | 32 track (28 dense), segments 26 (inset 3) | 30 or 38 | open: see below |
| NotchListRow | 36 (owner sets 34 to 42), well 26 | 30 with well 22, or 38 with well 26 | open: see below |
| Picker row (audio list) | 34 on a 38 pitch, padding 6 | 30 on a 34 pitch | rows follow the list row |
| NotchTooltip | 22 | 22 (compact) | on the scale |
| NotchPill | 22 compact, 24 | 22 if not clickable, 26 if clickable | a clickable pill moves to 26 |
| NotchPanelHeader | 36, buttons 30 | 30 item plus padding | the kit's header row is 46 = 30 + 2 x 8 |
| NotchSlimSlider | 28, icon button 26 | 26 | the 2 around the button go |
| NotchToggleSwitch | 34 x 20, thumb 16 | exempt: a pill shape | 20 = 14 + 2 x 3 is a well |
| NotchKeycap | 16 or 18 | exempt: a micro shape | like the radius rule's micro shapes |
| NotchTile | 64 | tall role, not decided | |
| Hint footer | 22 collapsed, key chip 20 | 22 | on the scale |

### A conflict the scale creates: wells hold things

The radius rule puts a well and a track at padding 3. A track of 38 then holds segments of 32; a track of 30 holds segments of 24. Today a segmented control is a 32 track with 26 segments, and 26 is a scale step. Under D neither 30 nor 38 gives a 26 segment (that would need a 32 track, off the scale). A list row has the same shape: a well inside a row, with an inset that must be a spacing step (4 or 6, not 2): row 30 holds a well of 22, row 38 holds a well of 26, and today's 26 well in a 36 row has an inset of 5.

Two coupled questions follow:

1. **Segmented control**: track 38 (segments 32, as the icon bar already is: the two atoms become identical in height), track 30 (segments 24, one point under our own 26 minimum for a clickable thing and exactly the WCAG minimum), or a different well padding?
2. **List row and icon well**: row 30 with a 22 well (denser, one line of text), or row 38 with a 26 well (airier, room for a title and a detail line), or both (30 for one line, 38 for two)?

Not verified: whether the segments of a segmented control should count as targets (the track is the visible target). No source checked.

## Round 4 (2026-12-22): decision on the segmented control, B

The user, who asked that each question be prototyped alone (the first atoms prototype mixed two), chose **B**: the segmented control track is **30** with segments of 24, the same height as the buttons above it. The prototype and its specimen were deleted. Cost: the code has a 32 track with 26 segments (28 in dense cards): both become 30; the kit doc says 32 high (28 dense).

This corrects a reading of round 2: "a clickable element is at least 26" would have forbidden 24 segments. The rule in the entry is now: a standalone clickable control is at least 26; the inner content of a well or track (padding 3) is the outer height minus 6 and may be 24, the WCAG 2.2 minimum; nothing smaller than 24 is clickable. The icon bar (38 track, segments 32) and the text field stay 38. Still open: the list row and its icon well (queue).

## Round 5 (2026-12-22): decision on the list row, A; the detail asked as its own question

The user chose **A** on the list row prototype: **30 high with an icon well of 22** (inset 4), one line of text. The prototype and its specimen were deleted. Cost: the code has rows of 34 to 42 with a well of 26 (inset 5, or 6 in the picker); the kit says "well 26 (22 in dense lists), owner sets the height 34 to 42". With A the 26 well disappears from rows: the 22 is the well of a list row, and a 26 well remains only as an icon button.

The user then asked whether the detail line (title plus a smaller second line) can still exist in a 30 row, since A drops it. That is a separate question and a separate prototype: where the detail goes without making the row taller. Candidates drawn from what lists do: a muted value at the right edge, a muted word after the title, a second line squeezed inside the 30 (two lines of 11 and 9 are 24, so 3 above and below, the same as a well's padding), and a value shown only on the hovered row. A taller row (38) was already offered and not chosen.

## Round 6 (2026-12-22): decision on the detail of a list row, E

The user chose **E**: a list row (30, well 22) shows its detail as a muted 10px value at the right edge, **only on the hovered row**. The prototype and its specimen were deleted. Condition written into the entry: the keyboard-focused row shows it too, since a detail visible only to the pointer would be invisible to the keyboard (the notch is driven by keys as much as by the mouse). Cost: a state the user must always see (Connected, On, Off) cannot be the detail; it belongs in the trailing control of the row (a switch, a pill) or in the title. Rows that now have a second line (Wellbeing, Focus rules, Wi-Fi networks, Bluetooth devices) lose it or move it to the trailing slot or the hover value.

## Round 7 (2026-12-22): round 6 withdrawn, detail next to the title

The user withdrew the choice of E (detail at the right edge on hover): they had thought of the detail as also being a state, and the right edge must stay free for a state that is always visible (a switch, a pill, a value). New idea: the detail appears only on the hovered (and focused) row, **right after the title**, so it never takes the room of the state. Prototype "List row 30: detail next to the title, on hover": the state (switch or pill) always at the right, the detail after the title with a gap or a dot, cut with an ellipsis before the title when the row is narrow. The entry no longer states a rule for the detail until the user chooses. Open question for the entry: what a "state" is (a value the user must see without hovering: on or off, connected, a count) against a "detail" (an explanation that can wait for the hover).

## Round 8 (2026-12-22): decision, B

The user chose **B**: the detail of a list row appears on the hovered row, right after the title, behind a dot, in 10px muted; the state that must always be visible stays at the right edge. The prototype and its specimen were deleted. Written into the entry, with two additions of ours, not confirmed one by one: the keyboard-focused row shows the detail like the hovered one (the notch is driven by keys too), and the definition of state (visible without hovering) against detail (can wait). Cost: rows with a second line today (Wellbeing, Focus rules, Wi-Fi networks, Bluetooth devices) move the line to the hover detail, or to a state at the right if it must always be seen; the list row's trailing slot (switch, pill, value) is the owner of the always-visible state.

## Round 9 (2026-12-22): what is left of "atoms: size assignment", and the panel header

The queue item asked which of 22, 26, 30 and 38 each atom takes. Measured against the entries now adopted, almost all of it is settled: button 30, icon button 30 or 26 dense, text field 38, icon bar 38, segmented control 30 (segments 24), list row 30 (well 22), tab 26 (strip 42), tooltip 22, switch and key cap exempt (shapes). What remains, from the census of round 3 and the code today:

- **Pill** (`NotchPill`, 54 uses, 22 or 24): it no longer has a job of its own. The choice went to the segmented control, the toggle to the switch, the notice to the dot and the word (`notice`); left is the small text action, which is the question of the `button` entry (a small button), not a size question.
- **Panel header** (`NotchPanelHeader`, 5 uses: Theme, Battery, Media, Clock panels and the gallery): 36 high in the code with 30 items (the kit doc says "46 = 36 + gap 10", and elsewhere "header rows are 46: 8 padding, 30 items"; the two numbers describe different things). The items become 26 (tab and icon button entries), so the header's height is a new question. This round's prototype `panel-header`.
- **Tile** (`NotchTile`, 64, radius 14, 2 uses in Battery control plus the gallery) and **tall rows** (two-line rows, media heroes): a role of their own ("tall"), not decided; few uses, so after the header.

Web (one standard search, thin): only GNOME. An old GNOME 3.10 wiki page gives a header bar of 47 px, and a bug report says the height comes from the theme (text height plus padding); I found no current libadwaita number and nothing for Fluent or Material, so no number here is sourced. The decision rests on our spacing list: padding 6 (notch inset) or 8 (window inset) around a 26 item gives 38 or 42.

### Not verified in round 9

- Current libadwaita, Fluent 2 and Material 3 header heights (Material 3 compact top app bars and Fluent command bars were not found).

### Sources for round 9

- GNOME, [HeaderBar layout and style (wiki, legacy)](https://wiki.gnome.org/Design/Whiteboards/HeaderBars), [HIG: header bars](https://developer.gnome.org/hig/patterns/containers/header-bars.html)

## Round 10 (2026-12-22): decision on the panel header, B

The user chose **B**: the header of a notch panel is **42 high** (its 26 buttons plus 2 x 8), the same as the tab strip of a window, so there is one header height everywhere. The prototype `panel-header` and its specimen were deleted. The first version of the prototype (three bare headers, 4 px apart) could not be read; the second showed a whole 360 panel with the code's 36 as the baseline, and the user chose from it. What it costs: `NotchPanelHeader` goes from 36 to 42 and its buttons from 30 (radius 10, with a dash) to the 26 tabs and the 26 icon button; every panel that uses it (Theme, Battery, Media, Clock) grows 6 px, and the kit's "46 = 36 + gap 10" becomes 42 + 10 = 52 unless the gap changes with the spacing migration; the title block (14 plus 10 text, 27 tall) has 7 above and below. Left in the queue: the tile 64 and the tall rows.

## Round 11 (2026-12-22): tall things are not one role; the toggle tile first

Census of the heights between 50 and 86 in `objects/notch` and `uikit` (grep of `height:`): the toggle tile (64) and the Power hold-to-confirm tile (60); the cards of the Battery monitor (74, 70, 62, 58, 56, 54), the network and disk cards (58 to 70), the Wellbeing and Focus cards (64, 70), the calendar cell (66), the Theme carousel (84 to 86), Wi-Fi and VPN rows (50, 54). Rows with two lines are already ruled out by the `list-row` entry (30, one line), so "tall rows" is not a case to draw: those rows move to the hover detail. What is left is **cards of content** (a chart, a gauge, a number), whose height is the content plus the block inset and is not a control, and the **tile**, which is a control. So "tile and tall rows" splits: the tile now; the content cards belong to the radius and spacing entries (a card is its content + 2 x inset) and become a queue line if a rule is needed.

Tile (`NotchTile`, 64, radius 14; 2 uses in Battery control plus the gallery): an icon well of 26 at the top left, a drill-down chevron at the top right, title and status on one line at the bottom, 8 and 10 insets. Hold-to-confirm tile (Power): 60. The 64 is not derived from the spacing list (8 + 26 + 4 + 14 + 8 is 60).

Web (one standard search, thin): Android 16 quick settings tiles come in a 1 x 1 (icon only) and a 2 x 1 (icon beside the label) size; no pixel heights, no Material or GNOME spec found. So the sources only support that the icon-beside-text layout exists in the systems people know; the numbers are ours.

Candidates (one question: the tile's height and layout): **A: today, 64 stacked**; **B: 60 stacked** (derived: one height with the Power tile); **C: 38 on one line** (the large step: icon well 22, title over status, chevron at the right). Costs: A is off the scale; B is a different height from every other control and costs a 4 px change; C is on the scale and takes a third of the block's height, but the icon well shrinks to 22 and the status shares the line with a chevron, so a long status ("Headphones - 80%") is cut sooner.

### Not verified in round 11

- Pixel sizes of the Android, GNOME or iOS toggle tiles; how the status text of Bluetooth devices (a name and a battery) fits in the narrow width of C.

### Sources for round 11

- 9to5Google, [Android 16 quick settings resize report](https://9to5google.com/2024/10/28/android-16-quick-settings-resize-report/); Android Authority, [Android 16 resizable quick settings](https://androidauthority.com/android-16-resizable-quick-settings-3494426)

## Round 12 (2026-12-22): decision on the tile, C

The user chose **C**: the toggle tile is **38 high on one line** (icon well 22, title over status, chevron at the right), not 64 stacked and not 60. The prototype `tile-size` and its specimen were deleted; the tile is a new draft entry `tile` with the real component `UiTile` (hover, pressed, disabled, keys, a chevron with its own target) and the specimen `Tiles`. What it costs: the icon well is 22 and no longer 26; the status shares the line with the chevron, so a long status is cut sooner (the Bluetooth device name with a battery figure, not tried in the prototype, is the case to watch at migration); the Power tile (60, hold to confirm) must follow to 38 and keep its sweep, which is not drawn yet; each row of tiles in the panels is 26 shorter; the marker of the current item is a tone only until the interaction-states question for tiles is asked. Left open from this thread: the cards of content (54 to 74) are not controls and need a rule in the radius or spacing entry, not a prototype.

## Round 13 (2026-12-23): the icon well of an on tile (a question of the tile entry)

Flagged by the user on 2026-12-23: the solid accent well of an on tile was copied from `NotchTile`, and chosen by nobody. Since then the button kinds are decided (a main action is an accent label, nothing filled with the accent), and the icon button's on state is a `softAccent` fill with an accent glyph. The tile is already `softAccent` with an accent status when on, so the well is the only element left that could be solid. No web research is needed for a colour inside an already decided fill, but a round is due (rule): the Material 3 and Apple Control Center tiles (filled icon circle on an on tile) are the model of today's look; I did not search again for this, and say so. Candidates: **A: a neutral well** (the off well, an accent glyph), **B: today's solid accent well** (baseline, breaks the rule), **C: a stronger soft well** (`softAccentFill`, accent glyph). Contrast of the glyph (needs 3:1, Ocean dark / light): A on about the soft accent, 7.18 / 4.33; B `accentFg` on accent 11.20 / 5.28; C 5.29 / 3.73. Costs: A makes the on state differ from off by the tile fill and two accents (glyph, status), a quiet well; B is the strongest signal and the one solid accent in the interface; C is a visible well but a third shade of accent beside the tile fill and the status.

## Round 14 (2026-12-23): decision on the on well of a tile, C

The user chose **C**: the icon well of an on tile is `softAccentFill` with the glyph in `accent` (5.29:1 dark, 3.73:1 light, Ocean; a glyph needs 3). The prototype and its specimen were deleted and the temporary `wellLook` property was removed from `UiTile`. What it costs: the on tile has three shades of accent (the tile fill, the well, the status and the glyph in the accent colour); the solid accent well of `NotchTile` goes at migration; no button, icon button or tile is filled with a solid accent, as their entries say (the switch track still is, by its own entry). The tile's open points are now only the marker of the current item and the Power tile.

## Round 15 (2026-12-23): the marker of the current tile

The first of the two open points of the tile (the second is the Power hold-to-confirm tile). The entry `interaction-states` asks every atom for a line in the accent colour, with two accepted exceptions (the button and the segments, a tone only); the tile has none of that yet: today it has a tone only for an off tile and, in the component, nothing at all for an on tile (the tile did not change when it was the current item). So the question has two parts that I tie together here: the tone of an on tile as the current item (a new value, `softAccent` mixed with 8 percent of `fg`, the same in every candidate, not a choice) and the marker.

Web (one standard search, thin): the WCAG pages: focus visible is required at AA (2.4.7); the focus appearance criterion 2.4.13 (AAA) asks the indicator to contrast at least 3:1 with the unfocused state and a minimum area; one source cites 3:1 from 1.4.11 for non-text; nothing on cards or tiles in particular, and nothing on colour not being the only cue (1.4.1: not searched). So a tone alone (about 1.2:1) does not meet 2.4.13 and is not enough for 1.4.11 in a strict reading; the user has accepted it for buttons and segments knowingly.

Candidates: **A: the tone only**; **B: the list row's 2px line at the left, 14 high**; **C: the tab's 1px line at the bottom, as wide as the title**. Costs: A follows the button but fails the 3:1 and leaves a keyboard user with a faint cue; B reuses the line of the atoms that are rows, and sits next to the icon well; C reuses the tab's line, a hairline at the bottom edge of a card with a round corner of 12, and is far from the icon. The on tile's extra tone is new.

### Not verified in round 15

- The reading of 1.4.11 and 2.4.13 for a tile (sources disagree on what the 3:1 is measured against); 1.4.1 (colour alone); how the 8 percent mix reads in the light and the other themes.

### Sources for round 15

- W3C, [Understanding 2.4.7 Focus Visible](https://www.w3.org/WAI/WCAG22/Understanding/focus-visible), [Understanding 2.4.13 Focus Appearance](https://www.w3.org/WAI/WCAG22/Understanding/focus-appearance); Level Access, [Focus indicators: WCAG requirements and best practices](https://www.levelaccess.com/blog/focus-indicators-wcag-requirements-and-best-practices/); Sara Soueidan, [Designing accessible focus indicators](https://sarasoueidan.com/blog/focus-indicators/)

## Round 16 (2026-12-23): decision on the marker of the tile, A

The user chose **A**: the current tile is marked by its tone only, with no line, and added the principle that **the mouse and the keyboard must have the same visual behaviour** (already the rule of the entry `interaction-states`; the weakness of a tone alone for the keyboard is accepted). The prototype and its specimen were deleted and the temporary `markerLook` property and the two lines were removed from `UiTile`. What it costs: the current tile is about 1.2:1 against the card in dark (under the 3:1 of the rule and of WCAG 2.4.13); the tile joins the button and the segments among the accepted exceptions of `interaction-states`; the tone of an on tile as the current item (`softAccent` mixed with 8 percent of `fg`) stays as a value I chose, now part of the entry. B (the list row's line) was the candidate that followed the written rule; A follows the user's exceptions. Left for the tile: the Power hold-to-confirm tile.

## Round 17 (2026-12-23): the Power tile and how a hold is shown

The second open point of the tile. Census (`IslandBatteryPower.qml`, `IslandBatteryPanel.qml`): six tiles in a grid of two columns, 60 high, radius 14, an icon well of 36 and a 13px bold label with a status line (Instant, Hold 0.75s, Holding...); three kinds in the code: instant actions drawn with an accent fill and a solid accent well (Lock, ReLomo), held neutral ones (Suspend, Logout) and held dangerous ones (Reboot, Shutdown) with a soft red fill and a red glyph; a held one fills with a horizontal sweep over 750 ms, in a stronger soft red or accent; keys: arrows move, Enter holds, U L S E R P run directly; the focus is a 1.5px ring.

What the decided entries already say for it: the tile is 38 high, one line, with a 22 well and a title over a status (so the status line "Hold 0.75s" fits as it is); no solid accent fill and no accent fill for an action (entries `button`, `tile`), so Lock and ReLomo are no longer accent tiles; a danger action is red on the neutral fill, and armed (here: while held) takes the soft red; the current item is the tone (round 16). So the rest look is applied, not asked; the one thing left that only the Power tile has is **how the hold is shown**. That is this prototype, with the rest fixed as said (flagged: the loss of the accent look of Lock and ReLomo, and the red glyph and status at rest, are applications of the button rules to a tile that nobody confirmed; the report asks).

Web: not searched again for this round (a hold-to-confirm gauge is a specific pattern; the earlier danger search of `button.md` round 3 covers the red). I say so instead of citing.

Candidates: **A: the fill sweep** (the code today, the whole tile is the gauge); **B: a 2px line along the bottom edge**; **C: a ring around the icon well**. Costs: A is the loudest and what the user knows, but it changes the tile's colour and covers the text for a moment; B is quiet and far from the icon, like the tab's line; C is next to the icon and draws attention to the glyph, a small shape (26) so the progress is subtle, and needs a canvas.

### Not verified in round 17

- Sources for hold-to-confirm patterns; how the three read at the 60 percent step at scale 1.25 and in the light.

## Round 18 (2026-12-23): decision on the Power tile, A

The user chose **A**: a hold in progress is a **fill sweeping from the left** over the tile, as the code does today, in `softDangerFill` for a dangerous tile and `softAccentFill` for the others. The prototype and its specimen were deleted, the temporary `holdLook`, the bottom line and the canvas ring were removed from `UiTile`, and `danger` and `holdProgress` are real properties. What it costs: the sweep changes the tile's colour and covers the text for a moment (it is the loudest of the three); a tile held and a tile "on" use the same soft accent fill family, so a held non-danger tile can look briefly like an on one; the Power tiles lose the accent look of Lock and ReLomo and the red fill of Reboot and Shutdown (now a red glyph and status on a neutral fill, an application of the button's danger rule that nobody confirmed one by one); the 1.5px focus ring of the code goes (the current tile is a tone, round 16). The tile entry has no open point left.
