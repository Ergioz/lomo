# Research: the spacing scale (paddings, gaps, margins), what the code uses, what the main systems do, and how it must fit the radius rule (living document, one section per round).

Feeds the future `spacing` entry. Each round appends what was learnt and what was decided; nothing here is a rule until the user adopts it in an entry. Heights of controls and rows (26, 30, 34...) are a separate element ("size scale") and are not decided here.

## Round 1 (2026-12-21): census, systems, constraints from the radius rule

### What our code uses (census of `objects/**/*.qml`, `obsidian_notch.css`, `thunar.css`)

| Kind | Values and counts |
| --- | --- |
| `spacing:` (gap between siblings) | 8 (101x), 6 (81x), 4 (45x), 10 (23x), 2 (17x), 3 (14x), 5 (13x), 12 (13x), 1 (13x), 14 (6x), 24 (5x), 7 (4x) |
| left and right margins | 8 (43x), 6 (42x), 10 (38x), 12 (28x), 9 (24x), 4 (17x), 16, 18, 7, 5, 3, 28 |
| top and bottom margins | 8 (8x), 4, 10, 9, 56, 2, 6, 5, 44, 36, 34, 3 |
| CSS padding (Obsidian, Thunar) | 8, 6, 10, `6 10`, `1 6`, `8 12`, `5 10`, `2 10`, `12 14`, `8 14`... |
| CSS gap | 4 (10x), 8, 10, 6 |
| Heights of rows and controls (not part of this element) | 26 (39x), 30 (20x), 22 (16x), 28 (14x), 32 (13x), 34 (11x), 24 (11x), 40, 36, 20 |

Reading: three values (8, 6, 4) carry most of the gaps; 10, 12, 2 and 3 are real secondary values; 1, 5, 7, 9, 14 are noise (one-off values). Margins have a 9 (24x) and a 10 (38x) next to 8, so the 8/10 boundary is blurred.

The kit documents: window body 10px padding and 10px gaps, header rows 46px with 8px padding, everything inside a block inset 8px, header to body 10, between cards 8, between tiles 6, notch panel side margin 22 (11 per side in the doc: "Island adds 22px side margins").

### What the radius decision already fixed (see `radius.md`, rounds 3 and 5)

The concentric chains use these paddings: window block 8, card 4, well and track 3; notch island margin 12, card 6, well and track 3. So the set {3, 4, 6, 8, 12} is already in use by an adopted rule. The window gap of 10 is not in that set; neither is the ring (4) which is a different thing (the Niri border).

### What the systems do

| System | Base and scale | Notes |
| --- | --- | --- |
| Material 3 | 8dp base unit, `space100` = 8, tokens are multipliers of it; type and icons on a 4dp grid | Margin = space between the screen edge and content, gap = space between elements in a container. Cards 16 side padding with 8 max spacing between cards; chips 8 between; dividers 16 inset; side sheets 24 padding. Archived guidance: margins and gutters 8, 16, 24 or 40 |
| Fluent 2 | 4px base unit; the global ramp also has 2, 6 and 10, which exist so icon padding lands on the 4px grid | The full ramp was not confirmed (names such as `spacingHorizontalS` = 8, `M` = 12 are from memory) |
| Radix Themes | 9 steps: 4, 8, 12, 16, 24, 32, 40, 48, 64 (from a third-party copy, not the official table) | Steps 1-3 are 4 apart, then they widen |
| Atlassian | 8px base, tokens `space.0` to `space.100` (0 to 8px) for small and compact pieces | External spacing at least equal to internal spacing |
| Incode (Prizma) | 4px steps up to 16 for component internals, then 8px steps for layout | A hybrid: fine inside, coarse outside |
| Carbon (reported) | 8px increments with 4px for fine adjustment | not verified |
| Genesys Spark | gap and padding by container size: extra small 4, small 8; padding 12, 24, 32 | |
| Apple HIG | no published 8pt grid or table of paddings between controls; the 8pt grid with 4pt steps is a community convention; tap targets 44pt | Standard margins come from layout guides |
| GNOME HIG / libadwaita | not confirmed: the 6 / 12 / 18 / 24 values are not documented in what was found; a GNOME bug shows the HIG once said 12 for a spacing whose function argument was 6 | Wikimedia Codex lists 6 (associated elements) and 12 (associated and unassociated) as steps |

### Principles that came out

1. **Base unit and half steps**: nearly everything is a 4 or an 8 base. A half step (2, 6, 10) exists to fix optical alignment (Fluent: icon padding) and for dense layouts. 4 suits dense and desktop interfaces with a sub-grid; 8 is easier to compute (several sources, split on desktop versus mobile).
2. **Fine inside, coarse outside** (Incode, Carbon): small steps for the internals of a component, larger steps between groups. The same shape as our radius chain: paddings shrink with nesting.
3. **Proximity**: outer spacing is at least the inner spacing, otherwise groups merge (Atlassian, Genesys, Dialpad). Our window has block inset 8 and gap between blocks 10 (holds); card padding 4 and gap between cards 8 (holds); notch card padding 6 and gap 6 (equal: borderline).
4. **A short list, named by role**, not by number alone (Material gap/margin, Wikimedia associated/unassociated).
5. **Same value for the same purpose**: two cards in a row have identical padding (stated by several systems).
6. **Not found**: a comparison of geometric against linear spacing scales for rhythm and perceived density.

### Constraints this adds to the decision

- The scale must contain what the radius rule uses: 3, 4, 6, 8 and 12 (unless the radius decision is reopened).
- The odd values (1, 5, 7, 9, 14) have no home and would become the nearest step.
- Two values compete near 8: 10 (window gaps, header to body, 38 margins) and 8 (block inset, 101 gaps). If both stay, the scale has two values 2 apart, which many systems avoid; Fluent has 10 only as an icon-alignment half step.
- The notch margin was 22 (11 per side in the kit); the radius decision set it to 12.

### Open questions for the prototypes

- One scale for every surface (window and notch), or per-root scales like the radius roots? The radius rule used one rule with two roots; spacing may need the same.
- Keep 10 (window gap) or fold it into 8 or 12? It touches the Niri window box geometry (ring 4, band 16) and Obsidian/Thunar/LibreWolf paddings.
- Is 3 a spacing value, or only the padding of wells and tracks (a radius-rule detail)?
- Named roles on top of the numbers: which roles exist (well, card, block, gap between rows, between items, between cards, between blocks, margin)?

### Not verified in round 1

- Material 3's full token table (`space100` to `space600` values): only the 8dp base and the multiplier rule were confirmed.
- The complete Fluent 2 ramp and its token names.
- Radix's official pixel table (only a third-party copy).
- GNOME HIG spacing values, Carbon's scale.
- Geometric against linear spacing scales.

## Sources

- Material 3, [Spacing](https://m3.material.io/styles/spacing/overview), [Cards](https://m3.material.io/components/cards/specs), [Layout](https://m3.material.io/foundations/layout/layout-overview/overview)
- [Fluent 2, Layout](https://fluent2.microsoft.design/layout)
- [Radix Themes, Spacing](https://radix-ui.com/themes/docs/theme/spacing) (values from a third-party copy)
- [Atlassian, Spacing](https://atlassian.design/foundations/spacing); [Genesys Spark, Spacing units](https://spark.genesys.com/latest/foundations/spacing/spacing-units-gsdMWu8p); [Prizma (Incode), Spacing](https://developer.incode.com/design-and-ux/spacing/); [GitLab Pajamas, Spacing](https://design.gitlab.com/product-foundations/spacing); [Wikimedia Codex, Spacing tokens](https://doc.wikimedia.org/codex/latest/design-tokens/spacing.html)
- Apple, [Human Interface Guidelines, Layout](https://developer.apple.com/design/human-interface-guidelines/layout); [Apple Developer Forums, spacing recommendations](https://developer.apple.com/forums/thread/750368)
- [GNOME Human Interface Guidelines](https://developer.gnome.org/hig); [GNOME bug 95773 on spacing](https://bugzilla.gnome.org/show_bug.cgi?id=123535)
- 4pt against 8pt: [Base, Spacing](https://docs.base.org/mini-apps/design-ux/foundations/spacing), [Uxcel, base unit](https://app.uxcel.com/courses/design-systems-intro/spacing-sizing-803/defining-a-base-unit-for-spacing-3284)

## Round 2 (2026-12-21): scope and the 10px gap, a finding about the window radius, two prototypes

### Decisions taken with the user at the start of round 2

- **One scale for the window and the notch** (not one per root as for the radius).
- **The 10px of the window is open to discussion**, because it can be useful.
- **Heights of rows and controls are a separate element** ("size scale", in the queue). Reasons: spacing is a pure scale (space around and between things), while a height is the size of an element and depends on text size, icon size, the 24px minimum target (WCAG 2.2) and the paddings themselves (row height = content + 2 x padding); deciding the spacing first lets the heights be derived from it, not the other way round, and doing both together would triple the prototype and mix decisions with different reasons.

### A finding that is not about the gap: the window is less round than its blocks

`WINDOW_RADIUS` is 12 (`objects/lomo-ctl/rs/src/targets/mod.rs`, shared with the screen frame's `cornerRadius` 12 and the band). The blocks inside the window have the adopted root radius 16. So a block is rounder than the window that contains it, and the nest window > block measures x1.62 with an 8px gap, x1.58 with 10 and x1.55 with 12: the gap hardly changes it, the two radii do. The concentric radius for a block at the window's corner would be 12 - gap (2 at gap 10, floor 4), nowhere near 16. This is the least concentric nest of the whole system and is outside the radius entry, whose root is the block. It goes to the queue as "window radius against block radius" (the window radius also fixes the screen frame and the ring, so it is not a free choice).

### Prototypes built (Prototypes tab)

1. **The 10px gap**: the same window with the body padding and the gap between blocks at 8, 10 and 12, every padding and gap painted as a band, with the window > block and block > card zooms. The proximity rule (outer gap at least inner padding) holds in all three: the gap against the block inset 8 is equal at 8, larger at 10 and 12.
2. **The set of values**: three scales as a ruler, with how many of the 335 gaps counted in the code are off the scale, the roles each value serves and what it does to the radius rule.

| Scale | Values | Gaps to move | Radius rule |
| --- | --- | --- | --- |
| A | 3, 4, 6, 8, 12, 16, 24 | 76 | unchanged; the 10 goes to 8 or 12 |
| B | 2, 3, 4, 6, 8, 10, 12, 16, 24 | 36 | unchanged; 8 and 10 are 2 apart |
| C | 4, 8, 12, 16, 24 | 171 | notch card padding 6 becomes 8, so notch controls 6 become 4, well padding 3 becomes 4 |

### Open after round 2

- Which of 8, 10, 12 for the window gap, and whether 12 (equal to the notch margin) is attractive as the one "outer margin" value.
- Whether to keep a 10 in the scale (B) if the gap goes to 8 or 12: then it has no role.
- What the window radius against the block radius should be (new element in the queue).

### Round 2, revision: the first prototype was unreadable

The user could not tell the three windows apart and did not understand the prototype. Causes: the candidates differ by 2 to 4 pixels, the window was a tiny abstract mock, the bands and the corner-gap zooms added noise without saying what to look at. Rebuilt as a file-manager window at real size (toolbar, sidebar, content, status bar), no overlay by default, a "Measures" switch in the top bar to paint the gaps, no zoom, and a question in plain words that says what to look at and that a tiny difference is a valid answer (the choice then rests on consistency). The window radius mismatch stays in the queue as its own element.

### Round 2, second revision: smaller gaps added, the scale prototype parked

- The user wanted to see gaps below 8: 4 and 6 added to the window prototype (4, 6, 8, 10, 12). Below 8 the gap between blocks is smaller than the 8px inside a block, which breaks the proximity rule on purpose, to see what it looks like.
- The "set of values" prototype (three rulers) was removed: the user did not understand what the rulers and numbers stood for. The question it asked is not visual: it is a choice of a short list of allowed distances and of how much existing code moves. It is parked until the window gap is chosen (the gap decides which values the list must contain), and will come back as plain words: the list in big numbers, what changes for the user, and a count of places in the code. The three candidate lists and their costs stay in round 2 above (A 3-4-6-8-12-16-24: 76 gaps move; B with half steps 2-3-4-6-8-10-12-16-24: 36 move; C strict 4-8-12-16-24: 171 move and the notch controls go from 6 to 4).

## Round 3 (2026-12-21): decision on the gap, and the analysis of the list of allowed distances

### Decision: the gap between window blocks is 6

The user chose **G6** on the real-size window prototype (candidates were 4, 6, 8, 10, 12). It applies to the body padding and to the gap between blocks of a window. It is smaller than the 8px block inset (the proximity rule "outside at least inside" is deliberately not followed here; the user saw 4 and 6 next to 8, 10 and 12 and chose 6). The prototype and its specimen were deleted. The decision is recorded here and enters the `spacing` entry when the scale is adopted. Consequence for the scale: 6 must be a step (it is also the notch card padding, the tile gap and the GNOME toolbar spacing), and the 10 loses its main role.

### What the systems' lists have in common (second search)

| System | Steps (px) | Source status |
| --- | --- | --- |
| Atlassian | 2, 4, 6, 8, 12, 16 (20 and 24 unconfirmed) | space.025 = 2 confirmed by the token file; 4, 6, 12, 16 from a secondary reference |
| Carbon | 2, 4, 8, 12, 16, 24, 32, 40, 48, 64, 80 | current foundations page |
| Tailwind | 2, 4, 6, 8, 10, 12, 14, 16, 20, 24 (a 4px base with half steps) | official docs; no stated rationale for the half steps |
| Radix | 4, 8, 12, 16, 24, 32, 40, 48, 64 | third-party copy |
| Fluent 2 | 4 base with 2, 6 and 10 to align icons | official layout page; full ramp not enumerated |
| GNOME / libadwaita | 6 for margins and spacing between widgets (toolbars, Gtk.Box examples) | libadwaita style classes; the HIG pages gave no numbers |
| Material 3 | multiples of 8 (`space100` = 8) | spacing page; token table not confirmed |

Reading: **4, 8, 12, 16, 24 are in every list.** 2 and 6 appear in Atlassian, Tailwind, Fluent and (6) GNOME. **10 appears only in Tailwind and Fluent** (a half step), never in Atlassian, Carbon or Radix. 3 appears nowhere. Our code uses 8, 6, 4 for most gaps.

### Principles

1. **Steps must be far enough apart to tell them apart.** Weber's law: the smallest noticeable change is a proportion of the starting value. In a scale each step should differ from the previous one by a fixed minimum proportion; no source gives the number for UI spacing (a hypothesis from one experimental write-up; the nearest value is a common reading of about 25 to 33 percent for a clear difference). Steps closer than that (8 to 10 is x1.25, 10 to 12 is x1.20) are hard to see and invite inconsistent use.
2. **Fine inside, coarse outside** (Carbon and Incode): the first steps are small (2, 4, 6) for component internals, the later ones larger (12, 16, 24) for layout. It is the same shape as the radius chain.
3. **Roles, not only numbers** (Curtis, "Space in Design Systems"): five kinds of space cover almost every layout rule: **inset** (padding all around), **inset squish** (less vertical than horizontal padding, buttons and rows), **inset stretch** (more vertical, form fields), **stack** (vertical gap between siblings) and **inline** (horizontal gap). Tokens are named by role and size (`inset-m`, `stack-s`), so a designer chooses a role and the number follows.
4. **Few, named steps**: no evidence on the ideal count (Radix 9, Carbon 11 and more, Telerik 40); sources only warn that too many variants get used inconsistently and too few make the system brittle.
5. **Linear against proportional**: nearly all scales are linear multiples of a base (4, 8, 12, 16, 24, with a widening step); none was found that compares it with a geometric one.

### Our requirements, from decisions already taken

- The radius rule needs 3, 4, 6, 8, 12 (paddings of wells, cards in a window, cards in the notch, block inset, notch margin).
- The window gap is 6 (above). The notch margin is 12.
- Larger steps for sections and panel edges are needed (16, 24: used 5 times for 24 today).
- The control heights are not in this scale.

### Candidate lists, measured

Step ratio = each step divided by the previous one. "Gaps to move" counts `spacing:` values of the code that are not in the list (census of 335).

| List | Steps | Smallest ratio between steps | Gaps to move | What it needs from decisions taken |
| --- | --- | --- | --- | --- |
| A | 3, 4, 6, 8, 12, 16, 24 | 1.33 (all steps are 1.33 or 1.5, alternating) | 76 | nothing: it holds every value of the radius rule and the gap 6 |
| A2 | 2, 3, 4, 6, 8, 12, 16, 24 (A plus a hairline 2) | 1.33 | 59 | nothing; the 2 is for hairline gaps only |
| A3 | 4, 6, 8, 12, 16, 24 (no 3) | 1.33 | 90 | well and track padding 3 becomes 4 (the inner radius stays at the floor 4) |
| B | 2, 3, 4, 6, 8, 10, 12, 16, 24 | 1.20 (10 to 12) and 1.25 (8 to 10) | 36 | nothing, but the 10 has no role after G6 |
| C | 4, 8, 12, 16, 24 | 1.33 | 171 | no 6: the gap 6 and the notch card padding 6 are lost, the notch controls become 4 |

A is the only list whose steps alternate x1.33 and x1.5 (3, 4, 6, 8, 12, 16, 24 are the series 2^n and 1.5 x 2^n): each step is far from its neighbours by a similar proportion, and it equals Atlassian's list for 4, 6, 8, 12, 16. Its odd member is the 3 (well and track padding), which no other system has.

### Roles under list A (a first mapping, to be discussed)

| Role (Curtis) | Where today | Value |
| --- | --- | --- |
| inset, well | padding of a well or a track around chips and segments | 3 |
| inset, card | window card 4; notch card 6 | 4 or 6 |
| inset, block | block inset 8; notch margin 12 | 8 or 12 |
| inset squish | buttons and rows (more horizontal than vertical padding) | to measure |
| stack, tight | between rows of a list, between items of a card | 4 |
| stack, related | between tiles, between cards | 6 |
| inline | between buttons and chips of a row | 4 or 6 |
| gap, blocks | between the blocks of a window, window body padding | 6 (decided) |
| gap, sections | between groups of a panel, panel edge | 12, 16, 24 |

### Open questions for the next round

- Keep the 3 (A) or move it to 4 (A3)? It only matters for wells and tracks.
- Is a hairline 2 a spacing value, or an exception (A2)?
- Should roles (inset, squish, stack, inline) be part of the spacing entry, with a table per role and root, or is the plain list enough for the first version?
- Is the Weber-based minimum ratio (about 1.33) a rule to adopt ("no two steps closer than x1.33"), or only a hint?
- Squish insets: what vertical and horizontal paddings do buttons and rows really use (measure the CSS and QML first).

### Not verified in round 3

- Atlassian `space.250` and `space.300` (20 and 24) and part of the list by a secondary source; Carbon 40 to 80 from one page; Radix by a third-party copy; the full Fluent ramp; Material 3's token table.
- GNOME HIG spacing pages: no number found there; only libadwaita's 6.
- Weber fraction for spatial gaps in UI: none found; the 1.33 is a reading, not a measurement.
- How many steps a scale should have: no study found.

### Sources for round 3

- Atlassian, [Spacing](https://atlassian.design/foundations/spacing) and the [tokens file](https://cdn.jsdelivr.net/npm/@atlaskit/tokens@13.0.4/figma/atlassian-spacing.json)
- Carbon, [Spacing](https://carbondesignsystem.com/elements/spacing/overview/)
- Tailwind CSS, [Customizing spacing](https://v3.tailwindcss.com/docs/customizing-spacing)
- Radix Themes, [Spacing](https://radix-ui.com/themes/docs/theme/spacing)
- Nathan Curtis (EightShapes), [Space in Design Systems](https://eightshapes.com/articles/space-in-design-systems/)
- libadwaita, [Style classes](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/1.5/style-classes.html); GNOME, [Boxes (tutorial)](https://developer.gnome.org/documentation/tutorials/beginners/components/box.html)
- Weber's law and spacing: [Perceptual Scaling vs Linear Systems in UI](https://lalithaar.github.io/Interdisciplinary-Systems-Research-Lab/experiments/Perceptual-Scaling-vs-Linear-Systems-in-UI) (an experimental write-up, not a study); [Weber-Fechner law](https://en.wikipedia.org/wiki/Weber%E2%80%93Fechner_law)
- Apple, [SwiftUI padding](https://developer.apple.com/documentation/swiftui/view/padding(_:_:)) and [ViewSpacing](https://developer.apple.com/documentation/swiftui/viewspacing): the default is chosen by the system, no fixed number
- Scale size: [Syracuse](https://designsystem.syr.edu/documentation/design-tokens/spacing), [Telerik](https://www.telerik.com/design-system/docs/foundation/spacing/), [Prizma](https://developer.incode.com/design-and-ux/spacing/)

## Round 4 (2026-12-21): decision, list A

The user chose **A**: 3, 4, 6, 8, 12, 16, 24. Adopted in `data/entries/foundations/spacing.md` (with the gap 6 of round 3). Reading of the open questions, so it is on record: keep the 3 (A, not A3); no hairline 2 (A, not A2); the minimum ratio between steps (x1.33) is written in the entry as the rule for adding a new step, not as a hint; the roles of round 3 are listed in the entry, the decided ones (well 3, card 4 or 6, block 8, margin 12, gap between blocks 6) apart from the provisional ones (rows and items 4, tiles 6, cards 8, sections 12 or 16, edge 24); the paddings of buttons and rows (squish) are still to be measured. These readings were not confirmed one by one: if any is wrong, say so and the entry changes.

What the choice costs: 76 of 335 gaps move (the 10, 2, 1, 5, 7, 14), the 38 side margins of 10 and 24 of 9 move, the kit's 10px window gaps become 6, and the card padding of 12 and notch margin of 22 in the kit disappear. The 3 is a step only for wells and tracks.
