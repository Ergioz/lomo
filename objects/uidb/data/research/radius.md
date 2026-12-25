# Research: corner radius, what the main design systems do and what it means for the lomo scale (living document, one section per round).

Feeds the `radius` entry and the "Radius scale" prototype. Each round appends what was learnt and what was decided; nothing here is a rule until the user adopts it in an entry.

## Round 1 (2026-12-21): the main systems, nesting, height

### What the systems do

| System | Scale | What it says about use |
| --- | --- | --- |
| Material 3 | none 0, extra small 4, small 8, medium 12, large 16, large increased 20, extra large 28, extra large increased 32, extra extra large 48, full | Ten steps, symmetric and asymmetric shapes use the same scale. Cards 12, side sheets 16, basic dialogs 28, full-screen dialogs 0. Buttons default to full (pill), and a team that wants less rounding remaps them to a smaller step |
| Fluent 2 | none 0, small 2, medium 4, large 8, x-large 12, circle 50% | Default for most rectangles is 4. Shapes under 32px tall drop to 2. Buttons and dropdowns 4, large buttons 8, popovers and sheets 12, circle for personas |
| libadwaita (GNOME) | `--window-radius` 15; boxed lists and cards 12 (a 2021 commit moved list radii from 8 to the card radius) | The window radius variable follows whether the window is floating or maximised (square when maximised) |
| Apple (SwiftUI) | no fixed scale: `ConcentricRectangle`, `concentricCornerRadii` | A nested shape's radius is the container's radius minus the distance between the corners. `concentric(minimum:)` sets a floor; a computed zero gives a square corner. WWDC25 session 356: if nested shapes look off, make them concentric |
| Radix Themes | six-step scale multiplied by a theme-wide `radius factor` | Panels (Card, Dialog, Popover) inherit the theme radius, they have no radius prop of their own |
| Height-scaled systems (Hightouch, Galaxus, Prizma) | radius grows with element height | Small radius for elements under about 32px, 8 for controls, a full pill only where a round form carries meaning (avatars, icon buttons, badges, switch tracks) |

### Principles that came out

1. **Concentric nesting**: the inner radius is the outer radius minus the padding between them (Cloud Four, Piccalilli, Prizma, Apple). The same radius on both layers makes the gap uneven: thicker or thinner at the corners than at the sides. The formula assumes equal padding on all sides.
2. **Radius follows size**: the smaller the element, the smaller the radius (Fluent drops under 32px, Galaxus under 32px, Hightouch scales by height).
3. **A pill is a meaning, not a default**: reserved for round-by-nature things (Prizma, Porsche, Grafana). Use a large pixel value for a pill, because a percentage gives an ellipse on a non-square element.
4. **Few steps, named by role**: every system keeps the scale short and ties each step to a kind of surface.
5. **A floor**: when subtracting padding gives zero or less, the corner stays square or takes a minimum (Apple).

### What it says about the lomo kit today

Our scale is 16 / 14 / 10 / 8 with an 8px inset inside every block (`docs/notch-ui-kit.md`, Obsidian). Checked against principle 1:

| Nest | Concentric radius would be | We use | Verdict |
| --- | --- | --- | --- |
| Window 12 inside ring 4 | 12 + 4 = 16 | 16 (ring and band) | Concentric by design |
| Icon bar track 10, segment inset 3 | 7 | 8 | Close enough |
| Block 16, inset 8, card | 16 - 8 = 8 | 14 | Not concentric: 6px too round, the gap is uneven at the corners |
| Block 16, inset 8, row or button | 8 | 10 | 2px too round |
| Card 14, inset 8, well or control | 6 | 10 | 4px too round |

So the kit is concentric only at the window box, and the interior steps (14, 10) were chosen as a visual scale, not derived from the insets. This is the main finding of round 1: a scale of 16/14/10/8 cannot be concentric with an 8px inset at every level.

### Options that follow from the principles (not yet prototyped)

- **Concentric by construction**: pick the inset first (8 or 6), derive each level (parent minus inset) with a floor. With inset 8 and a 16 block: 16, 8, then the floor (e.g. 4). With inset 6: 16, 10, 4.
- **Larger blocks so the interior stays rounder**: block 24, inset 8 gives 16, then 8: rounder, and concentric, but the L1 blocks themselves become much rounder than today.
- **Height-scaled controls inside a concentric frame**: blocks and cards concentric, controls (under 32px) take one fixed small radius, pills only for the round-by-nature set.
- Keep the kit scale and accept the unevenness, as a stated choice.

### Not verified in this round

- libadwaita: the button and entry radii (6?) and the popover radius were not confirmed; only `--window-radius` 15 and the 12 card value. Source to read: `_common.scss` and `doc/css-variables.md` in the libadwaita repository.
- Radix Themes: the pixel value of each of the six steps and how the factor scales them. Source: the theme radius page and the package's `styles.css`.
- Apple HIG: only the SwiftUI documentation and WWDC25 session 356 were reached, not the HIG page itself, so no Apple pixel numbers.
- Visual weight of radius on small controls: no source found, to be judged on prototypes.

### Questions for the next round

- What inset does each level of the kit really use (blocks 8, cards 12 padding, rows 10...), measured, so the concentric options can be computed from real numbers?
- How much does a 2-6px mismatch show in practice at our sizes? A prototype with a gap overlay (the distance between the two outlines drawn along the corner) would show it.

## Sources

- Material 3, [Corner radius scale](https://m3.material.io/styles/shape/corner-radius-scale), [Cards](https://m3.material.io/components/cards/specs), [Dialogs](https://m3.material.io/components/dialogs/specs)
- [Fluent 2, Shapes](https://fluent2.microsoft.design/shapes)
- libadwaita, [CSS variables](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/1.7/css-variables.html); GNOME Software commit "Use same widget radius as libadwaita" (2021)
- Apple, [ConcentricRectangle](https://developer.apple.com/documentation/swiftui/concentricrectangle), [concentric(minimum:)](https://developer.apple.com/documentation/swiftui/edge/corner/style/concentric(minimum:)), [WWDC25 session 356](https://developer.apple.com/videos/play/wwdc2025/356)
- Cloud Four, [The math behind nesting rounded corners](https://cloudfour.com/thinks/the-math-behind-nesting-rounded-corners/); Piccalilli, [Relative rounded corners](https://piccalil.li/blog/relative-rounded-corners); Jakub Krehel, [Details that make interfaces feel better](https://jakub.kr/work/concentric-border-radius)
- [Radix Themes, Radius](https://radix-ui.com/themes/docs/theme/radius)
- Height-scaled systems: [Hightouch](https://hightouch-ui.vercel.hightouch.com/foundation/border-radius), [Galaxus](https://www.galaxus.ch/designsystem/foundations/border-radius-design), [Prizma](https://developer.incode.com/design-and-ux/shape/), [Porsche](https://designsystem.porsche.com/v4/tokens/border/)

## Round 2 (2026-12-21): measured insets, the corner-gap number, first prototype of four candidates

### Real insets in the kit (from `docs/notch-ui-kit.md` and the QML)

| Nest | Padding | Outer radius | Inner radius |
| --- | --- | --- | --- |
| Window body, ring to window | 4 (ring) | 16 | 12 |
| L1 block, to its children (rows, cards, tabs) | 8 | 16 | 10 / 14 |
| Card (`NotchCard`), to its controls | 12 (10 vertical on slider cards) | 14 | 10 |
| Picker list card, to its rows | 6 | 14 | 10 |
| Icon bar and segmented track, to a segment | 3 | 10 | 8 |

The paddings are 12, 8, 6, 4 and 3: no single inset, so no single scale can be concentric everywhere unless the insets are unified too.

### The measure

For an outer radius R, a padding p and an inner radius r, the gap on the corner diagonal is `p*sqrt(2) + (r - R)*(sqrt(2) - 1)`; at the sides it is p. The ratio corner/side is 1.00 exactly when r = R - p. The prototype prints it for two nests per candidate.

| Candidate | block > card | card > control |
| --- | --- | --- |
| A kit today (16/14/10/8, insets 8/12/6) | x1.31 | x1.28 |
| B strict concentric from 16 (16/8/4/4, insets 8/6/3) | x1.00 | x1.14 (floor) |
| C concentric from 24 (24/16/10/6, insets 8/6/4) | x1.00 | x1.00 |
| D concentric frame, fixed small controls (20/12/8/6, insets 8/8/4) | x1.00 | x1.21 |

### Open questions after round 2

- Is a corner gap 30% thicker than the side gap (kit today) visible and bothersome at real sizes, or is the softness of 14 and 10 preferred? The user's eye decides, on the zoom and on the window.
- C is the only candidate concentric at both nests while keeping control 10, but it needs blocks of 24 and unified insets (8, 6, 4). Is a 24px block acceptable, and would a card padding of 6 (today 12) be too tight?
- B and D show the cost of the alternatives: a squarish interior (B) or one uneven nest (D).
- Controls under 32px: a fixed small radius (D) versus derived (B, C).

## Round 3 (2026-12-21): decision

The user chose **B, strict concentric from block 16**: radii 16 / 8 / 4 / 4, paddings 8 / 6 / 3, floor 4. Adopted in `data/entries/foundations/radius.md`; candidates A, C and D and the prototype specimen were deleted.

What B costs, so it is on record: the interior is squarer than the old kit (cards 8 instead of 14, controls 4 instead of 10), cards hold 6px of padding instead of 12 (denser), and `card > control` still measures x1.14 because the floor lifts a derived 2 to 4.

Left open: where the scale applies (app windows and the notch panels, or windows only), how the code is migrated, and whether the floor should drop to 2 or the card padding to 4 to make `card > control` exactly concentric.

## Round 4 (2026-12-21): three follow-up questions after choosing B, each with its own analysis

The three questions left open by round 3 are separate decisions, but two of them are coupled (see "How they connect").

### Q1. Where does the scale apply: app windows only, or the notch panels too?

What we know of our own geometry (from `objects/notch/qml/Island.qml`): the open panel's body has a bottom radius of 24 and ear radii of 16 (12 and 16 when idle); the screen frame's corner radius is 12; the panels sit in 22px side margins; cards are 14, tiles 14, controls 10. The notch is not a window: it is a surface that grows out of the screen edge and shares corners with the screen frame.

What the sources say:
- Apple (WWDC25 session 310, "Build a SwiftUI app with the new design"): every element is designed with a curvature that sits within the radius of its container, the window being the example; window radii differ by window style, and titlebar-only windows keep a smaller radius that wraps the controls. Different containers have different root radii, but one concentric rule.
- Apple's `ConcentricRectangle` and `concentric(minimum:)`: the rule is one, the container supplies the root.
- Material 3: one scale for all surfaces, with large components taking larger steps (dialogs 28, side sheets 16, cards 12), not a second system.
- No source found that gives overlay or floating surfaces a different shape *language* from window content; they differ in root radius.

Reading: the unit that should be shared is the **rule** (child = parent - padding, floor), not the table 16/8/4. Each root surface (window 16, notch body 24, a menu) supplies its own radius. The question is then whether the notch's root and margins are re-derived (its 22px margin is far larger than the window's 8, so the same rule gives a square card at the bottom corner: 24 - 22 = 2), kept as they are, or reduced.

Candidates to prototype: **N1** the notch keeps the old scale (two shape languages); **N2** the notch takes the table B as is (16/8/4/4); **N3** the same rule with the notch's own root (body 24) and a reduced margin so the cards stay round (24 / 12 / 6 / 4 with margins 12 and 6).

### Q2. Card padding: 12, 8, 6 or 4?

What the sources say:
- Proximity: the space outside a group is at least the space inside it, otherwise groups merge (Atlassian, Genesys Spark and others). A smaller card padding is fine as long as the gap between cards stays larger.
- Spacing scales are base-4 or base-8 (Atlassian 8, Azure DevOps 4); 4, 6 and 8 are all on a 2-or-4 grid, 12 too.
- Density in Material changes *dimensions*, not padding: each density step shrinks a component's height by 4 (a 36px button becomes 24 at -3), because reducing padding hurts usability; each component has a floor. Reading: keep the row and control heights, and spend the saving on padding only where the targets stay large.
- WCAG 2.2 target size (2.5.8, AA): pointer targets at least 24x24 CSS pixels, or enough spacing around smaller ones. Our controls are 30px, so padding does not decide target size; row height does.
- Padding against radius (CSS model): the radius of the content edge is the radius minus the padding; once padding is at least the radius, the content area has square corners, so nothing in it can poke out of the rounded corner. With card radius 8, a padding of 8 or more makes the content rectangular; at 6 or 4 the content corner is still slightly rounded, which is fine for content that has its own rounded background (rows, wells) and matters only for bare text near a corner.

Reading: padding is a density choice that the concentric rule then constrains: for a card of radius 8 and a control radius of 4 the exact padding is 4. A larger padding means the control radius would be below the floor.

Candidates to prototype: padding **12** (today), **8**, **6** (option B as chosen), **4** (exactly concentric with the floor), all on the same real content, with the two measures printed.

### Q3. Concentricity of card > control: floor 4, floor 2, or a different padding?

What the sources say:
- Apple's `concentric(minimum:)`: when the computed radius is below the minimum the minimum wins, and a computed zero is a square corner. So a floor is standard practice, and Apple prefers a small floor over a bigger discrepancy.
- Fluent keeps a 2px step (small badges, shapes under 32px drop to 2), so 2 exists in a shipping system. Mozilla removed its 2px token in its latest redesign ("used quite a bit in code but doesn't have any use in modern designs"): the evidence cuts both ways.
- Rendering: a 2px radius is 2.5 device pixels at our 1.25 scale. WebKit and Firefox have recorded artifacts with small and fractional radii (radii rounded down after scaling, stripe artifacts at a 1.25 device pixel ratio). QML renders its own rounded rectangles and does not have those two bugs, but GTK CSS and Obsidian (Electron) do, and we render in all three.
- No source gives a minimum radius for the legibility of small controls: to be judged on the prototype, at 1.25 scale.

Reading: exactness can be bought three ways: lower the floor (control 2), lower the card padding (4), or change the chain so that every padding equals the step (uniform inset 6: 16 / 10 / 4).

Candidates to prototype: **(a)** padding 6, floor 4 (option B as adopted, x1.14); **(b)** padding 6, floor 2 (exact, 2px controls); **(c)** padding 4, floor 4 (exact, denser); **(d)** uniform inset 6 with the radii derived from it (block 16, card 10, control 4: exact at both nests, blocks have 6 instead of 8).

### How they connect

Q2 and Q3 are one trade-off seen twice: for a card of radius R and a control of radius r, exactness needs padding = R - r. Choosing the padding (Q2) therefore fixes the exactness (Q3), unless the floor or the card radius moves. Q1 is independent in principle, but its answer decides whether the notch's 22px margin and 14px cards are re-derived by the same rule, which depends on Q2.

### Sources for round 4

- Apple, [WWDC25 session 310](https://developer.apple.com/videos/play/wwdc2025/310/) and [session 356](https://developer.apple.com/videos/play/wwdc2025/356); [concentric(minimum:)](https://developer.apple.com/documentation/swiftui/edge/corner/style/concentric(minimum:))
- [Atlassian, Spacing](https://atlassian.design/foundations/spacing); [Genesys Spark, Spacing units](https://spark.genesys.com/latest/foundations/spacing/spacing-units-gsdMWu8p); Microsoft Azure DevOps, [Spacing](https://developer.microsoft.com/en-us/azure-devops/design-basics/spacing)
- Material, [Applying density](https://material.io/design/layout/applying-density.html) (Material 2 page; the Material 3 numbers were not confirmed)
- W3C, [Understanding SC 2.5.8 Target Size (Minimum)](https://www.w3.org/WAI/WCAG22/understanding/target-size-minimum.html)
- CSS box geometry for radius and padding: the Mozilla bug [964222](https://bugzilla.mozilla.org/show_bug.cgi?id=964222) quoting the specification
- Rendering of small and fractional radii: [WebKit bug 34621](https://bugs.webkit.org/show_bug.cgi?id=34621), Mozilla bugs [1258112](https://bugzilla.mozilla.org/show_bug.cgi?id=1258112) and [2051358](https://bugzilla.mozilla.org/show_bug.cgi?id=2051358)

### Not verified in round 4

- Material 3's own density numbers (only the Material 2 density page was reached).
- Whether any system gives floating overlays a different radius language: none found.
- The notch's real vertical margins (only the 22px side margin is documented).

## Round 5 (2026-12-21): decisions on the three follow-ups

The user chose, on the round 4 prototypes: **Q1 N3** (the rule is shared and the notch is its own root: island 24, margin 12, card 12, control 6, inner 4, card padding 6), **Q2 P4** (card padding 4 in windows) and **Q3 c** (padding 4, floor 4). Q2 and Q3 agree (P4 is c). Adopted in the `radius` entry, which is now a rule with two roots instead of one table; the prototypes and their candidates were deleted.

Result, so it is on record:

| Level | Window | Notch panel |
| --- | --- | --- |
| Root | block 16 | island body 24 |
| Padding to the card | 8 | 12 |
| Card | 8 | 12 |
| Padding to the control | 4 | 6 |
| Control | 4 | 6 |
| Padding to the inner step (well, track) | 3 | 3 |
| Inner | 4 (floor) | 4 (floor) |

Corner gap: x1.00 at block > card and card > control in both chains; only the last step (control > inner) uses the floor.

Observation, not yet a rule: in both chains each radius is half the one above it (16, 8, 4 and 24, 12, 6) and each padding is half too (8, 4 and 12, 6). If a third root appears (a menu, a dialog), "halve the radius and the padding at each level, floor 4" gives a concentric chain without computing anything. To be confirmed on the first new root.

What the choices cost: the notch becomes denser at the sides (margin 22 to 12) and its cards rounder than window cards (12 against 8); window cards hold 4px of padding instead of 12, which is tight; the interior steps (control 4 or 6, inner 4) are squarer than the old 10 and 8.

## Round 6 (2026-12-23): window radius vs block radius (12 vs 16)

Found in spacing research round 2: `WINDOW_RADIUS` is **12** (`objects/lomo-ctl/rs/src/targets/mod.rs`, shared with `ScreenFrame.cornerRadius` 12 and the 4px ring making 16 outer), while the adopted window block root is **16** (`radius.md` round 5) with body gap **6** (`spacing.md` round 3). Because `16 > 12`, the child block is rounder than its parent window (corner gap pinched unevenly, x1.55–x1.62).

Web (macOS / SwiftUI `ConcentricRectangle`, Windows 11, GNOME / libadwaita):
- **Concentric formula**: `inner radius = max(outer radius - padding, floor)` keeps curves parallel with a uniform corner gap.
- **macOS**: ~10–12px outer window corners; inner cards/sidebars scale down via `ConcentricRectangle` / `outer - padding`.
- **GNOME / libadwaita**: ~12px outer window corners; inner cards use smaller radii (~6–8px) enforced by widgets.
- **Windows 11**: ~8px outer shell corners; inner elements step down accordingly.

Candidates (one question; body padding/gap fixed at `6` per `spacing.md`):
- **A: keep window 12, lower block to 6** (`12 - 6 = 6`, corner gap x1.00) — keeps Niri window corners, screen frame and ring unchanged (matches macOS/GNOME 12px outer norm). Cost: blocks become squarer (`6` instead of `16`), flattening the card/control chain (`6 → 4 → 4`).
- **B: keep block 16, raise window to 22** (`16 + 6 = 22`, corner gap x1.00) — preserves the entire adopted block chain (`16 → 8 → 4`) unchanged. Cost: Niri window corners, screen frame and ring become 10px rounder (`22`), far rounder than GNOME/macOS 12px.
- **C: today (window 12, block 16, gap 6)** — baseline showing the non-concentric mismatch (child rounder than parent).

### Not verified in round 6

- Whether Niri's rounded-corner clip and `ScreenFrame.qml` look clean at `22px` on a `14"` laptop at `1.25×` scale.
- Exact `ConcentricRectangle` macOS 26 window radius across apps (10–12px reported for recent macOS; unconfirmed for latest release).

### Sources for round 6

- Apple, [ConcentricRectangle (SwiftUI)](https://developer.apple.com/documentation/swiftui/concentricrectangle)
- Nil Coalescing, [Concentric corners in SwiftUI](https://nilcoalescing.com/blog/ConcentricCornersInSwiftUI/)
- GNOME, [Rounded corners in libadwaita](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/)

## Round 7 (2026-12-23): decision on window radius vs block radius, B

The user chose **B**: keep the adopted window block chain (`16 → 8 → 4`) and raise the outer window radius from `12` to **`22`** (`16 + 6 = 22`, corner gap **x1.00**). Updated `data/entries/foundations/radius.md` (recording `WINDOW_RADIUS = 22` and `ScreenFrame.cornerRadius = 22` under Drift until migration), deleted the prototype (`data/prototypes/window-block-radius.md`) and specimen (`qml/prototypes/WindowBlockRadius.qml`), and removed the line from `data/backlog.md`. What it costs: Niri window corners, the screen frame and the ring (`22 + 4 = 26` outer) become `10px` rounder at migration.
