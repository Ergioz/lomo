# Research: containers, the levels a panel is built of (tone, radius, inset, gap), one question per round.

## Round 1 (2026-12-26): how many levels, and what tone each

### What the code does (census of `objects/notch`)

- Fills: `softCard` 60, `softHover` 34, `cardFill` (= `softHover`) 14, `softDeep` 7, `bg` 2.
- Radii: 12 (88), 6 (62), 4 (15), 8 (3).
- Most panels are panel (`bg`) > card (`softCard`, r12) > some inner tiles or wells (`softDeep`).
- `cardFill` cards (Bluetooth, VPN, Wi-Fi, Media, Theme Studio) use the tone of the current item as their resting tone, so a hovered row inside them does not stand out (read from the code, not tried with the pointer).
- `docs/notch-ui-kit.md` still says L0 to L3 with `cardFill`, radius 14 and 10: it contradicts `content-card` and `radius`.

### Measured contrast (Ocean; `lomo uidb contrast level`)

| pair | dark | light |
| --- | --- | --- |
| card on panel | 1.14 | 1.10 |
| deep on card | 1.06 | 1.23 |
| hover on card | 1.12 | 1.06 |

### What the sources say

- Material 3 dropped elevation shadows for tone steps of one surface family (surface container lowest to highest).
- Apple has three grouped background levels; the third is for content nested in content.
- Windows guidance: in both modes the darker surface is the less important one.
- Radix: separate steps for a component's rest, hover and pressed, apart from the background steps.
- Equinor and Appian: do not put cards inside cards.

### Candidates

- **A, recessed (today)**: card `softCard`, inner block `softDeep`, hover `softHover`. Cost: the inner block is 1.06 on the card in dark.
- **B, one filled level**: only the card is filled; inside it, blocks are told apart by space. Principle: no cards in cards. Cost: tiles read as loose text until hovered.
- **C, raised**: each level lighter than the one under it (Material, Windows): inner block `softHover`, hover one step lighter. In light the card is white, so the inner block is darker (`softDeep`). Cost: a new hover tone.

### Not verified

- Dark tone values of the Material surface containers, and any rule of theirs on nesting.
- Fluent 2's layering page (not returned by the search).
- The hover tone on the inner block of C (not in the contrast table yet).

### Questions for the next rounds

Radius and inset per level; gaps between and inside containers; when a group deserves a container.

## Sources

- https://material.io/blog/tone-based-surface-color-m3
- https://developer.apple.com/documentation/uikit/ui-element-colors.md
- https://learn.microsoft.com/windows/apps/design/style/color
- https://www.radix-ui.com/colors/docs/palette-composition/understanding-the-scale
- https://eds.equinor.com/docs/components/surfaces/card
- https://docs.appian.com/suite/help/25.2/sail/ux-avoiding-clutter.html

## Round 2 (2026-12-26): decision, B (one filled level)

The user chose **B**: only the card is filled; blocks inside it are told apart by space and get a fill only as the current item. Entry `surfaces` (foundation), prototype and its specimen deleted. Read into it, not asked: controls (button, field, track, well, bar) are not blocks and keep their fills.

What it costs: tiles read as loose text until hovered, and the hover on a card is weak in light (1.06).

## Round 3 (2026-12-26): card padding, A (12 around loose content)

Shown on real captures of Weather and Focus rules, 12 against 6. The user chose **12**, what the code does; lists of rows keep 6. Recorded in the `radius` entry.

## Round 4 (2026-12-26): what goes inside a card

### What the code and the database say

`surfaces` says how many levels there are, not what a card holds. The kit doc has one line: two or more related controls live in a card; a single self-contained bar may stand alone. In the code, Bluetooth has its section title and Scan on the panel, Weather and Focus put titles inside the card, and Audio output boxes a single list.

### What the sources say

- Material: a card is about one subject, its content and actions together.
- Apple: a box is a group of logically related information and components; its title sits above it; no boxes inside boxes.
- GNOME: boxed lists hold rows (controls and information), for small static lists; the group header belongs to the preferences group, apart from the list (that it sits outside the box is read from the pattern, not stated by the page found).
- NN/g: a shared region groups more strongly than proximity; without one, space has to do it.
- Design systems built on Material (Aetna, Trimble): few actions per card, no unrelated content in one.

### Candidates

- **A, by subject**: one card per thing looked at, its title and actions inside (Material). Cost: a title row in every card, taller.
- **B, boxed lists**: a card holds only rows and content; titles and section actions sit on the panel above it (GNOME, Apple). Cost: the title belongs to its card only by nearness.
- **C, only to separate**: as B, but a panel with a single group has no card (NN/g, common region). Cost: two looks for the same list.

### Not verified

- The Material 3 card page itself and the NN/g article text (search excerpts only).
- Apple's grouped list and section header guidance (not returned).

## Sources

- https://www.nngroup.com/articles/cards-component/
- https://developer.apple.com/design/human-interface-guidelines/boxes
- https://developer.gnome.org/hig/patterns/containers/boxed-lists.html
- https://m2.material.io/components/cards
- https://design.aetna.com/web/card.html

## Round 5 (2026-12-26): page structure, the title included (replaces the card-content prototype of round 4, not decided)

The user asked whether the title is part of the containers too, and for fuller pages and more different ideas.

### Anatomy of a page (eight panels captured)

| part | examples |
| --- | --- |
| shell strip | status, clock (fixed, out of the question) |
| identity and navigation | title, subtitle, back, tab icons, minimise |
| view switch | Now/Hourly/7 days, Locations/Groups/Settings |
| page action | Places, add event, search, quick add |
| headline | 6°, Disconnected, 5h 14m, the timer |
| content | list, metric grid, chart, month grid |
| controls | tiles, sliders, switches |
| hint footer | Shortcuts (out of the question) |

### What the sources add

- iOS settings: a large title above inset grouped sections, header kept minimal. Material: the title in a top app bar, lists flush on the surface.
- One container style for a whole tree; do not mix cards and flush lists.
- Cards trade density for separation; uniform rows read better as a list.
- No source found that compares a title inside a card with one above it.

### Candidates

A cards by subject (today); B head block (title and navigation in a top card); C one sheet; D the title in the headline's card, the rest open; E title free, all content in one card (chrome against content); F no cards. All keep `surfaces` (one filled level).

## Sources (round 5)

- https://developer.android.com/design/ui/mobile/guides/patterns/settings
- https://saglitz.com/design/mobile-settings-lists
- https://blog.logrocket.com/ux-design/designing-settings-screen-ui/

## Round 6 (2026-12-26): structure C, and `surfaces` withdrawn

The user liked **C, one sheet** (one card per page, title included) and said it reopens the number of levels. The `surfaces` entry is back to draft; its migrated code stays until the new choice. Structure is held at C while the levels are asked again: A space only, B recessed sections, C raised sections, D lines (Android clusters with dividers; breaks the kit's no-hairline rule), E a second level only around what is pressed.

What one sheet changes: the sheet is a second background inside the panel, so a section fill would be the third tone and the current item the fourth.

## Round 7 (2026-12-26): decision, B (recessed sections) on structure C

The user chose **B**. A page is one card with the title in it; each group of content is a `bg` well. Entry `surfaces` rewritten and adopted again; prototype `sheet-sections` and the `PageStructure` specimen deleted.

What it costs: heavier than space alone; on the Control Center the wells read almost as separate cards; the current item inside a well is faint in light (`softHover` on `bg` 1.04) and was not drawn.

## Round 8 (2026-12-26): the current item inside a section

`softHover` on `bg` is 1.27 in dark and 1.04 in light. Candidates: A the tone as today, B a stronger tone inside sections, C the tone plus the accent bar for the pointer too (today the bar is the keyboard's alone, entry `interaction-states`), D in light a darker section with a white current row.

## Round 9 (2026-12-26): decision, a mix of C and D

The user chose **a mix of C and D**: the accent bar under the pointer too (C), and in light a darker section with a white current row (D); dark keeps the `bg` section and the `softHover` row. Tokens `sectionFill` and `sectionCurrent`; `UiListRow.currentFill`. Prototype and specimen deleted.

What it costs: pointer and keys look the same on a row again (the bar no longer tells them apart), and the section tone has one rule per polarity.

## Round 10 (2026-12-26): the head of the page

The user found title, back and tabs detached from the rest. Read from the adopted specimen: three different left edges (back, tab label, row icon), the same 12 between title, tabs and first section, and a head with no surface next to heavy wells. NN/g: a tab control is the labels, the indicator and the panel they switch. Candidates: A today, B one keyline and tight spacing, C the head as a section, D the tabs inside the content section, E the selected tab joined to the content. D and E merge the page's sections into one.

- https://www.nngroup.com/articles/tabs-used-right/

## Round 11 (2026-12-26): E (folder tabs), and the main bar asked

The user chose **E** of the head prototype for the view switch, with an accent line under or above the tab (asked in `folder-line`). Title, back and the main tabs are to be prototyped: they are the notch's main bar and will be an app's main bar. Candidates in `main-bar`: A flat on the card, B main tabs as folders of the page card, C the bar on the panel, D the bar as a section, E a rail. Not searched: this round is drawn from the adopted forms.

## Round 12 (2026-12-26): decision, a rail for the main tabs, the line under the folder tab

The user chose **E** of `main-bar` (rail) and **A** of `folder-line` (under). Entries `tab` (folder look), `panel-header` (rail) and `surfaces`; components `UiTabStrip.folder` and `UiRail`. Prototypes and specimen deleted.

What it costs: the rail takes 32 of the notch's width on a page with main tabs; its selected bar has the shape of the current-item bar of a row.

## Round 13 (2026-12-26): controls in a light section, A (white)

Found on the migrated Weather page: a `softDeep` button or track cannot be seen on a `softDeep` section. Shown on real captures: A white controls, B darker controls, C a lighter section. The user chose **A**. `theme.controlFill(item)` and `UiSection`. Cost: the hover of a white control is faint.

## Round 14 (2026-12-26): the gap between sections

### What the code does

- Sections and sibling blocks in a card are 6 apart on every page, the same as their distance from the card's edge (`IslandBatteryControl`, `IslandBatteryMonitor`, `IslandClockWellbeing`).
- Groups inside one section are mostly 12 apart (Focus rules, Places), 8 in Weather and Screen time.
- The `spacing` entry marks "between cards 8" and "between sections 12 or 16" as provisional.

### What the sources say

- Material 1 puts 8dp between cards; a Material 3 port uses 8px too.
- Dense-panel spacing pages found: 8 between cards, clearly more between sections than between cards.

### Candidates

- **A, 6 (today)**: the gap equals the inset from the card's edge. Cost: the least air; only the tone tells sections apart.
- **B, 8**: the provisional "between cards" step. Cost: the gap no longer equals the inset; 2 per gap of height.
- **C, 12**: proximity, a gap twice the inset. Cost: 6 per gap (24 on Monitor).

### Not verified

- The card spacing on m3.material.io itself; Apple's distance between grouped sections.

### Questions for the next rounds

The gap between the groups inside one section (12 or 8).

- https://m1.material.io/components/cards.html
- https://app.unpkg.com/material-inspired-component-library@6.0.0/files/components/card/README.md
- https://turingworks.github.io/vibecody/design-system/foundations/spacing/

## Round 15 (2026-12-26): decision, A (6 between sections)

Shown on real captures of Monitor and the Control Center, dark and light. The user chose **6**, what the code does: the same as the inset from the card's edge. Recorded in `surfaces` and `spacing`. What it costs: sections are told apart by tone alone, with the least air.

## Round 16 (2026-12-26): the gap between the groups of one section

### What the code does

- 12 between labelled groups: Focus rules, Focus history, Places, the agenda's days.
- 8 between the blocks of Screen time (total, chart, apps), which may be read as one group or two.
- The `spacing` steps around are 8, 12 and 16; sections are 6 apart (round 15) and have a fill, groups have only space.

### Candidates

- **A, 12 between groups**: the apps of Screen time count as a group of their own. Principle: inside a section only space separates, so it must be clearly more than the 4 and 8 inside a group. Cost: Screen time 4 taller.
- **B, as today**: 12 between labelled groups, 8 around a list that has no label. Cost: two values for one role.
- **C, 8 everywhere**: one tighter rhythm. Cost: groups and their own parts are spaced alike, so only the labels tell them apart.

## Round 17 (2026-12-26): decision, A (12 between groups)

The user chose **12** between the groups of one section, 4 or 8 inside a group. Screen time moved: the apps (Day and Week) and the eight weeks (Week) are groups of their own. Recorded in `surfaces` and `spacing`. What it costs: Screen time 4 taller on Day, 8 on Week.
