# Research: the tooltip (a short label that names a control on hover and on keyboard focus: what our code does, what the systems say, and the questions to decide one at a time (living document, one section per round).

Feeds the future `tooltip` entry and the component `UiTooltip`. Nothing here is a rule until the user adopts it. The icon tab needs it today (entry `tab`: an icon tab has an accessible name and a tooltip with the name on hover and on keyboard focus).

## Round 1 (2026-12-22): census, contrast, systems

### What our code does

- `objects/uikit/qml/NotchTooltip.qml`, one user (the window band, `objects/windowbox/qml/NotchWindowBand.qml`): one line, the label in `fontBody` (11) and a compact `NotchKeycap` per key, the **notch surface `theme.bg`**, radius 8, 22 high, 8px side padding, **no outline and no shadow**; the owner places it and sets `shown`; it never takes the pointer. Placement is the owner's: below the band, over the top of the window.
- Obsidian: `.tooltip` in `obsidian_notch.css` is restyled to the same look (`--lomo-bg`, radius 8, padding 3 8, body text, no shadow, no arrow, `kbd` as a 5px keycap in the card colour). An older rule above it (radius 14, a 30px shadow) is overridden.
- Thunar and GTK: the stock GTK tooltip, not restyled.
- The size scale says compact 22 is for things the user does not click (status bar, tooltip, hint footer).
- Nothing in the code shows a tooltip on keyboard focus, delays it, or dismisses it with Escape.

### Contrast (measured with `lomo uidb contrast tooltip`)

| Pair | Ocean dark | Ocean light |
| --- | --- | --- |
| the surface `bg` against the card (`softCard`) | **1.14** | **1.10** |
| the surface `bg` against `softDeep` | 1.07 | 1.11 |
| the text `fg` on `bg` | 18.37 | 15.67 |

The text is fine. The **tooltip surface does not separate from what it floats over**: 1.14:1 against a card in dark, 1.10 in light, and it has no outline and no shadow (decision 13 of the kit removed both). A practitioner guide asks for 3:1 between a tooltip and its adjacent surfaces (WCAG 1.4.11, third party reading); the tooltip over a window can sit on any colour, so only an inverted surface or a shadow can promise it.

### What the systems say (two searches today, partial)

- **WCAG 1.4.13 Content on hover or focus** (W3C Understanding): the tooltip must be **dismissible** without moving the pointer or the focus (Escape), **hoverable** (the pointer can move onto it and it stays) and **persistent** (it stays until dismissed or the trigger loses hover or focus); a delay before showing is not a timeout. The ARIA tooltip pattern agrees: `role="tooltip"`, linked to its trigger, Escape hides it, it shows on keyboard focus too (WCAG 2.1.1).
- **Material 3 plain tooltip**: the surface is the **inverse surface** with the inverse text colour (a high contrast pair), placed directly below or above the anchor, flush with its start, centre or end; a third-party port gives a maximum width of 200dp and padding 4 vertical, 8 horizontal. Not an official table.
- A practitioner guide asks 4.5:1 for the text and 3:1 for the surface against its neighbours (third party).
- Not found: Apple help tags, GNOME and Fluent tooltips, delay values, offsets.

### Questions, in the order to prototype (one per prototype)

1. **Surface**: how the tooltip stands out from what it floats over (today: the notch surface with no shadow, 1.1:1).
2. **Behaviour**: show delay, hide on leave, Escape, hoverable, keyboard focus.
3. **Placement**: below or above, the offset from the anchor, the arrow (none today), what to do at a screen edge.
4. **Content**: one line only, maximum width, keycaps after the label (decided in the code, not in an entry).

### Not verified

- Apple, GNOME and Fluent tooltip rules and numbers; Material's official numbers (delay 500ms, height, radius).
- How a shadow renders in the shell without a blur effect (the kit forbids glass; a plain offset shadow is not a gradient outline).
- The look over a window (an arbitrary colour) and on the wallpaper.

### Sources

- W3C, [Understanding 1.4.13 Content on Hover or Focus](https://www.w3.org/WAI/WCAG22/Understanding/content-on-hover-or-focus); MDN, [ARIA tooltip role](https://developer.mozilla.org/en-US/docs/Web/Accessibility/ARIA/Reference/Roles/tooltip_role); [Tooltip accessibility best practices](https://mgifford.github.io/ACCESSIBILITY.md/examples/TOOLTIP_ACCESSIBILITY_BEST_PRACTICES.html); Toyota, [popover accessibility](https://dx-playbook.toyota-europe.com/cds/components/popover-pages/accessibility/)
- Material, [Tooltips](https://material.io/go/design-tooltips); Android, [PlainTooltip](https://developer.android.com/reference/kotlin/androidx/compose/material3/PlainTooltip.composable); egui-material3, [tooltip port](https://docs.rs/crate/egui-material3/0.0.10/source/src/tooltip.rs)

## Round 2 (2026-12-22): decision on the surface, D

The user chose **D** on the prototype `tooltip-surface`: the tooltip surface is `softHover`, the tone of the current item. The prototype and its specimen were deleted. Written as the draft entry `atoms/tooltip.md`, the component `UiTooltip` and the specimen `TooltipShapes`. What the choice costs: it was the weakest of the four against the card (about 1.1:1; the inverse surface was 15:1) and the user accepted it, so the entry forbids adding a shadow or an outline to fix it; over a current tab the tooltip and the tab's pill share a tone, so a tooltip never goes over its tab; the kit's `NotchTooltip` (surface `bg`) and the Obsidian CSS change on migration. Open: behaviour, placement, content.

## Round 3 (2026-12-22): research for the behaviour, first question: the show delay

The behaviour has several parts and only one is a taste. **Rules from WCAG 1.4.13** (round 1): dismissible with Escape without moving the pointer, hoverable, persistent (no timeout), and shown on keyboard focus too. These are proposed to the user as rules, not as candidates; they are not drawn. What is a choice is **how long the pointer waits before the tooltip appears**, and whether the next tooltip appears faster.

Research (one search today, partial): SAP Fiori sets the standard mouse delay at **500ms**, the same for the exit, to avoid flicker from a passing cursor, 200ms between tooltips in a sequence, and shows touch tooltips at once; it notes that a 300 to 500ms hover often shows intent. Vuetify defaults to 700ms with a 300ms skip window and the Loke tooltip (modelled on Radix) too: after a tooltip closes, moving to a neighbour inside the window opens the next one at once. Not found: Material, Fluent and Carbon timings; Radix's own defaults (from memory 700 and 300, not verified).

Candidates (a keyboard focus always shows it at once; what changes is the pointer): **A: at once** (today's provisional behaviour, 0ms); **B: 500ms** (SAP's standard); **C: 500ms with a skip window** (a tooltip that opens within 300ms after another closed opens at once); **D: 300ms with the same skip window** (the lower end of hover intent). Costs: A flickers when the pointer crosses a strip and names things nobody asked about; B feels slow when scanning a row of icons; C and D need a little state (the time the last tooltip closed) in the owner of the group; D can show a tooltip for a pointer that is only passing.

### Not verified in round 3

- Material, Fluent and Carbon timings; Radix defaults; how a user perceives 300 against 500ms with our small icon strips (the prototype is interactive for that reason: hover the icons in the window opened with `lomo uidb window open`; a still capture shows nothing).
- Whether the exit should be delayed too (SAP says yes, 500ms; a hoverable tooltip needs a short grace to reach it).

### Sources for round 3

- SAP, [Fiori timing](https://www.sap.com/design-system/fiori-design-web/v1-154/foundations/interaction/timing); [Tooltips need a delay and then they need to skip it](https://daily.dev/posts/tooltips-need-a-delay-and-then-they-need-to-skip-it-master-dev-blog-iwdytbf63); Vuetify, [useTooltip](https://0.vuetifyjs.com/composables/plugins/use-tooltip); Close, [smart tooltip delay](https://www.github.com/closeio/smart-tooltip-delay); Frontend Masters, [delayed-then-instant tooltips](https://frontendmasters.com/blog/delayed-then-instant-tooltips-with-html-css-alone/)

## Round 4 (2026-12-22): decision on the show delay, C

The user chose **C** on the prototype `tooltip-delay`: the pointer waits **500 ms**; a tooltip reached within **300 ms** after another one closed (or while another is open) appears **at once**; the keyboard shows it at once. The prototype and its specimen were deleted. `UiTabStrip` implements it for its icon tabs. What the choice costs: the owner of a group of controls keeps a little state (the time the last tooltip closed); a lone icon always waits half a second. Still open and **not confirmed by the user** (the user answered only the delay): the WCAG rules proposed in round 3 (Escape dismisses, the tooltip stays while the pointer is on it, no timeout, keyboard focus) are written in the entry as proposed, and not implemented; placement; content.

## Round 5 (2026-12-22): the user's answers on dismissal, and a withdrawal of the WCAG proposal

The user answered the rules proposed in round 3: **Escape does not close the tooltip**; a tooltip **opens and closes by itself** when the pointer or the keys move to or away from the control; it **stays while the pointer is on the control**; **there is no timeout**; **the keyboard shows it**. So the dismissal rules are decided as the user wrote them and differ from WCAG 1.4.13 on one point: the criterion asks for a way to dismiss without moving the pointer or the focus, and here the only way is to move (a cost to write in the entry: a user who needs the tooltip out of the way must move the pointer or the focus). "Hoverable" (the pointer moving onto the tooltip) was not mentioned and the tooltip never takes the pointer, so it is not part of the rule.

## Round 6 (2026-12-22): research for the placement, first question: side and alignment

Research (one search today, partial, no authoritative number): systems default to a side and **flip** when the viewport edge cuts it (Primer: below and centred, depends on the room; Qualcomm: top; Adobe Spectrum: top with a main-axis offset of 7; ServiceTitan: flip and shift to stay in view, open away from the edge; shadcn: flip and shift along the edge; Perfetto: offset 0, plus 8 when there is an arrow). The 4px figure of our provisional placement was found nowhere.

Our code: the window band shows its tooltip below the band on the window's side; the tab strip shows it below the icon tab, its left edge on the tab's left edge, 4px under the tab (a provisional choice). Obsidian places its own tooltips (`.tooltip`) as Electron does, near the pointer.

Questions in order: (1) **side and alignment**; (2) the **gap** to the control (a step of the spacing list: 4, 6 or 8); (3) what happens at a **screen edge** (flip, shift, both).

Candidates for the first question, gap 4 in all: **A: below, starts at the control's left edge** (today); **B: below, centred on the control**; **C: above, centred**; **D: above, starts at the control's left edge**. Costs: a tooltip below a tab strip falls on the content under the strip; one above a strip at the top of a window leaves the window; a centred tooltip is wider than the icon and overflows near an edge sooner than a start-aligned one, which grows into the room; a start-aligned one points less clearly at a narrow icon.

### Not verified in round 6

- Material's, Fluent's and Carbon's placement rules; any source on 4, 6 or 8px; whether our strips sit near a top edge often enough for "above" to be a problem (the notch header and Obsidian's header are at the top of their windows, which argues for below).

### Sources for round 6

- Primer, [Tooltip](https://primer-docs-preview.github.com/product/components/tooltip); ServiceTitan Anvil, [Tooltip design](https://anvil.servicetitan.com/docs/web/components/tooltip/design.md); Adobe, [React Spectrum Tooltip](https://react-spectrum.adobe.com/v3/Tooltip.html); Chrome, [position aware tooltips](https://developer.chrome.com/docs/modern-web-guidance/guides/ui-atoms/position-aware-tooltips.md.txt); shadcn, [tooltip positions](https://www.shadcn.io/examples/tooltip-positions)

## Round 7 (2026-12-22): the placement must be dynamic; the prototype becomes the preferred side

The user rejected the question as drawn: the placement is **complex and must be dynamic**: the tooltip goes **below or above, and to the right or to the left, according to whether it fits in the window**. So the edge question (round 6, question 3) is not separate: it is the rule. Decided as the user said, and made precise by us (not confirmed one by one): the tooltip has a preferred side; it takes the other side when the preferred one has no room; it starts at the control's left edge and grows to the right, and when there is no room on the right it ends at the control's right edge and grows to the left; it is always kept inside the window. "The window" is the window the control is in (for the notch, the notch surface; for an app, its window), not the screen. The component `UiTooltip` now places itself from the control's rectangle with this rule (`anchorX/Y/W/H`, `prefer`, `gap`, `bounds`), and `UiTabStrip` uses it. The earlier prototype `tooltip-placement` (four fixed placements) was deleted.

What is left to choose is small and is the next prototype: **which side is preferred** (below, today, or above) with the rule fixed, shown on controls in the four corners of a small window, where the tooltip has to flip. The gap (4, 6 or 8) is the one after. Not verified: how the window bounds are obtained for each owner (a tooltip in a layer-shell surface of the notch has the surface as its window); a control that is wider than the tooltip (a button); a tooltip wider than the window.

## Round 8 (2026-12-22): decision on the preferred side, A

The user chose **A**: below first, above when it does not fit (and the same horizontal rule). The prototype and its specimen were deleted. The component already prefers below. Cost: a header strip at the top of a window always gets its tooltip over the content, and the footer controls flip above.

## Round 9 (2026-12-22): research for the gap to the control

Research (one search today): **4px** is the common default: Adobe Spectrum (4 on desktop, 5 on mobile), Carbon's current spec (4, token `spacing-02`; its older version had 8), Semrush Intergalactic, Innovaccer, the Pennsylvania design system; **8px** is the next step (HomeBase; UXPin's general advice of 4 to 8 so a tooltip does not get dismissed by accident); outliers 10 and 16. No system uses 6, which is on our spacing list (4, 6, 8, 12).

Candidates, the three steps of our list that can be a gap: **A: 4** (the provisional value and the common default); **B: 6**; **C: 8**. The tooltip is 22 high, so the gap is 18, 27 and 36 percent of it. Costs: a small gap makes the tooltip look attached to the control but crowds a control that sits under it; a large gap covers more of what is under the control and makes the tooltip look detached.

### Not verified in round 9

- Material, Fluent and Apple distances; whether the gap should be measured from the control's edge or from its pill; how the eye reads 4 against 6 at the real size (the prototype is a picture, no hover needed).

### Sources for round 9

- Adobe, [Spectrum tooltip](https://spectrum.adobe.com/page/tooltip) and [React Spectrum](https://react-spectrum.adobe.com/v3/Tooltip.html); Carbon, [tooltip style](https://carbondesignsystem.com/components/tooltip/style/) and [v10](https://v10.carbondesignsystem.com/components/tooltip/style); Semrush, [tooltip](https://developer.semrush.com/intergalactic/components/tooltip/tooltip); Innovaccer, [tooltip usage](https://design.innovaccer.com/components/tooltip/usage/); UXPin, [tooltips](https://www.uxpin.com/studio/blog/what-is-a-tooltip-in-ui-ux/)

## Round 10 (2026-12-22): decision on the gap, A (4)

The user chose **A**, a gap of **4** (the common default of Spectrum, Carbon, Semrush and others; a step of our list). The prototype and its specimen were deleted. The component already used 4; the entry now says it is chosen. Cost: the tooltip sits close to what is under its control.

## Round 11 (2026-12-22): research for the content, the long label

What is left is the content. Our tooltips today are short (a name, and a key: "Close  Mod C"). The question is the rare long label ("Open the downloads folder in the file manager"), which the rule "one line, 22 high" does not answer. Research: Material's plain tooltip has a maximum width of 200dp (a third-party port and the Compose default, from the round 1 search; its text wraps); the practitioner guides of round 1 and 6 say a tooltip is short and not for long text, and offer a different component (a popover, a toggletip) for more. Nothing found on truncating a tooltip with an ellipsis, which hides the very text the tooltip is for.

Candidates (the same long label, a short one and one with a key): **A: one line, no maximum** (grows as long as it has to, kept inside the window by the placement rule); **B: one line, at most 240, with an ellipsis**; **C: at most 200 wide, wrapping to more lines** (a tooltip taller than 22 for long text only). Costs: A can become wider than the control by a lot and fill the window; B cuts text the user came to read; C breaks "one line, 22 high" for the long case and needs a line height (the row is 22 for 11px text, 14 + 2 x 4; two lines would be about 36).

### Not verified in round 11

- Official maximum widths of Carbon, Fluent and Apple; how long our real labels are (the window band, the icon tabs and the notch controls have names of one to three words).

### Sources for round 11

- The sources of round 1 (Material plain tooltip, the egui port) and of round 6 (Primer, ServiceTitan).

## Round 12 (2026-12-22): decision on the long label, A

The user chose **A**: one line, no maximum width; a long label is never cut or wrapped and the placement rule keeps it inside the window. The prototype and its specimen were deleted. Cost: a very long label makes a wide tooltip (wider than its control by a lot) and a tooltip wider than its window is not handled (not seen in practice: our labels are short). The "one line, 22 high" rule holds without exception.

## Round 13 (2026-12-22): research for the keys

The last open point is how a key combination is drawn after the label. Today there are two looks: `UiTooltip` draws one cap for the whole combination ("Mod C" in a single 16 high cap), and `NotchTooltip` and Obsidian's `kbd` draw one cap per key.

Research (one search today, partial): systems **group the keys of one shortcut** (Nord's Kbd Group; Kuzenbo's group with a "+" separator); one design system (Mantle) makes **every key its own chip**, all of the same height and baseline; a common tooltip pattern is **the label followed by the key hint** ("Save changes" and the key beside it; Dynatrace's component puts an optional label above the shortcut); inside a tooltip the key changes its fill so that it stays readable on the tooltip's own surface (shadcn, Kuzenbo); Dynatrace advises showing shortcuts sparingly, not for every action. Not found: Fluent's and Apple's shortcut hint conventions (from memory Apple writes shortcuts as symbols at the right of a menu row; not verified).

Candidates, on the same three tooltips (no key, "Close  Mod C", "Fullscreen  Mod Shift F"): **A: one cap for the whole combination** (today's `UiTooltip`); **B: one cap per key** (today's `NotchTooltip`); **C: one cap per key with a muted "+" between** (the grouped look); **D: no cap, the combination as muted 10px text after the label**. Costs: A reads as one object but a long combination makes a wide cap; B shows each key clearly but a three-key combination is three caps and wider; C adds a character per key; D is the quietest and the tooltip stays the same height, but a key then looks like part of the label.

### Not verified in round 13

- Fluent's and Apple's conventions; how we write the modifier (`Mod` is the Super key on this system and the kit writes `Mod`, `⇧` for Shift in some places: the kit says `Mod ⇧ F`); the contrast of the key text on the `softHover` surface (`fgMuted` on `softDeep` cap: to measure).

### Sources for round 13

- Nord, [Kbd](https://nordhealth.design/components/kbd); Mantle, [Kbd](https://mantle.ngrok.com/components/kbd); Kuzenbo, [Kbd](https://www.mintlify.com/kuzenbodev/kuzenbo/components/kbd); Dynatrace, [KeyboardShortcutTooltip](https://developer.dynatrace.com/design/components/content/KeyboardShortcutTooltip/usage/); shadcn, [tooltip with keyboard shortcut](https://www.shadcn.io/examples/tooltip-with-keyboard-shortcut)

## Round 14 (2026-12-22): decision on the keys, B; the tooltip is adopted

The user chose **B**: one cap per key ("Mod", "Shift", "F"), 3 apart. The prototype and its specimen were deleted. `UiTooltip` takes `keys` as a string split on spaces and draws a cap for each. The entry `tooltip` is **adopted** (rounds 2 to 14: the surface `softHover`, 500 ms with a 300 ms skip window, opens and closes by itself with no Escape, dynamic placement preferring below at 4, no maximum width, a cap per key). What it costs: a three-key combination is wider than one cap; the key text is 3.78:1 in light, under 4.5; the kit's `NotchTooltip` and the Obsidian CSS change to the `softHover` surface when migrated.

## Round 15 (2026-12-22): the text of what is under a tooltip showed over it

On the hand check the user saw that the tooltip's pill looked transparent: the text of the controls under it ended up on top of it, and asked whether a shadow under the tooltip would help. Cause found: the surface `softHover` is opaque (alpha 1.0 in `NotchTheme`); the tooltip was drawn inside its owner with a local z, and the siblings after the owner (the second strip, the rows) were painted over it. Not a transparency problem, and a shadow would not have stopped text from being drawn over it. Fix: while shown, `UiTooltip` raises its z and that of each ancestor, and restores them when it hides (the kit does the same for the window band: "lifted above the others"). A first try, drawing it in the window's top layer, did not render in the database window (its capture grabs one item only) and was dropped. It remains cut by an ancestor that clips.

The shadow is a separate question: the user suggested it as a way to separate the tooltip from what is under it, and the surface is only about 1.1:1 against a card. It reopens the choice of round 2 (the entry says "no shadow"). Asked, not decided.

## Round 16 (2026-12-22): no shadow

The user answered the question of round 15: **no shadow**. The surface stays `softHover`, opaque and drawn on top; the weak separation against a card (about 1.1:1) stays accepted, as the entry already says. Nothing to change in the entry.

## Round 17 (2026-12-22): the hand check is accepted

The user tried the prototype `try-components` (icon tabs with their tooltip, closable tabs that scroll with the new-tab button, rows with switches) and said they like it. Taken as the acceptance of the behaviour as decided: the 500 ms and 300 ms timing, the scrolling strip, the line and the detail on a row, the switch with its check and cross. Not stated by the user and so not claimed: the 10px glyphs at scale 1.25 on the laptop and the wheel in particular. The prototype and its specimen were deleted.

## Round 18 (2026-12-23): tooltip on a disabled icon control

Question from the queue: today `UiIconButton` with `enabled: false` drops hover and keyboard focus (per `interaction-states`), so no tooltip appears. Should a disabled icon control show a tooltip on hover?

Web (Atlassian, Fluent 2, Material 3, WCAG 2.1/2.2):
- **Atlassian Design System**: explicitly says not to put tooltips on disabled buttons because they are not interactive; keep the control enabled or show static helper text instead.
- **Microsoft Fluent 2**: discourages tooltips on disabled items because they fail discoverability; favors keeping the control enabled and explaining on click via message/flyout/dialog.
- **Material 3**: recommends avoiding hiding crucial state reasoning behind hover-only mechanisms.
- **WCAG 1.4.13 & 3.3.2**: natively disabled controls cannot receive keyboard focus, so a hover-only tooltip fails the focusability requirement of 1.4.13.

Candidates (one question; everything else follows `icon-button`, `tooltip`, `interaction-states`, `radius`, `spacing`):
- **A: no tooltip (today)** — matches `interaction-states` (disabled = no hover, no focus) and Atlassian / Material 3 / WCAG. Cost: if why an icon button is disabled is not obvious from context, the user gets no hint on hover.
- **B: tooltip on hover only** — shows the standard `UiTooltip` (22 high, radius 8, `softHover`, 500 ms delay, below at gap 4) over a `0.5` opacity disabled `UiIconButton` when the pointer rests on it. Cost: violates `interaction-states` ("disabled takes the pointer away") and is unreachable by keyboard unless disabled controls become focusable (`aria-disabled` pattern).

### Not verified in round 18

- Apple HIG and GNOME/libadwaita specific rules for tooltips on insensitive/disabled icon buttons.

### Sources for round 18

- Atlassian Design System, [Tooltip usage](https://atlassian.design/components/tooltip/usage)
- WCAG 2.1/2.2, [1.4.13 Content on Hover or Focus](https://www.w3.org/WAI/WCAG21/Understanding/content-on-hover-or-focus)
- Decareto, [Tooltips on disabled buttons](https://www.decareto.com/blog/tooltips-on-disabled-buttons/)

## Round 19 (2026-12-23): decision on tooltip of a disabled icon control, A

The user chose **A**: disabled icon controls show **no tooltip** (same rule as `interaction-states`: `enabled: false` takes hover and keyboard focus away). The prototype (`data/prototypes/tooltip-disabled.md`) and its specimen (`qml/prototypes/TooltipDisabled.qml`) were deleted, the rule is written into `data/entries/atoms/tooltip.md`, and the backlog line is removed. What it costs: when context alone does not explain why an icon button is unavailable, hovering gives no hint (prefer static helper text or keeping the control enabled with an explanation on click). The `tooltip` entry has no open design question left.
