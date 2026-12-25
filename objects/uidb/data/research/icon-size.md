# Research: the sizes of icons: what the code uses, what is already decided, and how a short list can follow from the size scale (living document, one section per round).

Feeds a future entry `icon-size` (a foundation next to `icon-style`, which draws the glyph; this places it in its box). It is the open `icon size` item of the queue and the last question of the icon button. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-22): census, what is decided, the sources

### What the code does

`objects/theme/data/metrics.json` (read by `NotchMetrics`) names **eight icon sizes**: large 16 (header buttons: 4 uses), tab 15 (header tabs: 2), medium 14 (tiles, rows, fields: 7), button 13 (buttons: 3), small 12 (pills: 6), tiny 11 (2), bar 18 (the icon bar: 2) and barActive 20 (the active segment of the bar: 1). Raw `size:` values on `NotchGlyph` add more: 14 (22 uses), 12 (14), 13 (8), 16 (5), 15 (4), 11 (7), 9 (2), and 18, 22, 24, 26, 28, 36 (the larger ones are media and hero icons). Six sizes between 11 and 16 within five pixels, plus 18 and 20 in the bars.

### Already decided

- The glyph inside a **tab** is 14 (tab research round 27), in an **icon button** 14, in a **list row** well 14, the glyph of a **switch** knob 10 (an exception inside a 16 knob).
- The size scale: every row, button, tab and field is 22, 26, 30 or 38 high, **content 14** plus twice a spacing step (4, 6, 8, 12): the 14 is "an 11px text line or the 14px icon". So 14 is already the icon of the 22, 26 and 30 steps.
- `icon-style`: the optical size follows the icon size, `opsz = clamp(size, 20, 48)`, so every icon under 20px draws at opsz 20; the weight is 300 for all.

### What the systems say (one search today, weak)

Systems tie the icon to the control height by steps rather than one size: Halstack pairs 16 with the smallest, 20 with small buttons, 24 with standard icons and 32 with default buttons in a compact UI; Carbon's buttons are 24, 32, 40 and 48 high (icon sizes not in the excerpt); a gov design system says the icon takes the size of its button unless overridden; GitLab found that a 16px icon in a 34px button broke the specified height by one pixel. Equinor says the icon size does not follow the text next to it. Nothing found for Fluent and Primer. In short: **a few steps, chosen by the height of the control**, which is what our size scale already does for the text.

### The question (one prototype)

Which sizes remain, and which control gets which. The heights are the scale's: 22 (compact), 26 (small), 30 (medium), 38 (large: the icon bar and the text field). Candidates, drawn on the same five places (a compact 22 pill with an icon, a 26 icon tab and a 26 icon button, a 30 icon button, a 38 icon bar of three segments): **A: one size, 14, everywhere** (the content height of the scale); **B: two sizes**, 14 up to 30 and 18 in the 38 bar (today's bar size); **C: three sizes**, 12 for the 22 compact, 14 for 26 and 30, 18 for 38. A micro size of 10 (the knob glyph, a key cap) is outside the list in every candidate. Costs: A is the simplest and keeps one icon everywhere, but a 14 icon in a 38 bar (0.37 of the height) looks small; B follows the scale at its two ends; C has three sizes against the four heights, and a 12 icon at opsz 20 is drawn lighter than it should (a 12px glyph below the font's smallest optical size).

### Not verified

- Fluent, Primer and Apple; how our icons look at 12 against 14 at scale 1.25 (the laptop); whether the media and hero icons (22 to 36) are icons or illustrations (they are left out).

### Sources

- DXC Halstack, [height tokens](https://developer.assure.dxc.com/halstack/16/foundations/height/); IBM Carbon, [button style](https://www.carbondesignsystem.com/components/button/style); Equinor, [icon](https://eds.equinor.com/docs/Next/components/data-display/icon); GitLab, [button icon size fix](https://gitlab.com/gitlab-org/gitlab-ui/commit/9f052693a0e54e4881c73cc11488e7684c185020); Hungarian DAP, [icon button](https://services.gov.hu/design-system-dev/webcomponents/icon-button)

## Round 2 (2026-12-22): the user wants two sizes, a bit larger

The user chose the shape (two sizes) and asked for them a bit larger than 14 and 18. Candidates of the new prototype: **A** 14 and 18 (the reference); **B** 15 and 20; **C** 16 and 20; **D** 16 and 24. The rule the scale gave ("content is 14") is not kept by B, C and D: the heights of the controls stay 22, 26, 30 and 38 (the scale is the container), but the margin around the icon shrinks: with 16 a 22 box has 3px around it, a 26 box 5, a 30 box 7; 15 is an odd size and falls on half pixels at the laptop's scale 1.25 (18.75 device pixels); 16 and 20 are clean at 1.25 only for 16 (20 device pixels) and 20 (25). A size change like this also moves the optical size: every icon under 20 is drawn at opsz 20, so a 16 icon is drawn with the heavier look of a larger optical size at a smaller size, which makes it bolder than a 14. The list row's well (22) is drawn in the prototype with the small icon because it is the tightest place.

## Round 3 (2026-12-22): decision, C (16 and 20)

The user chose **C**: two sizes, **16** for the small controls and **20** for the 38 bar. The prototype and its specimen were deleted. Written as the adopted foundation `foundations/icon-size.md` (specimen `IconSizes`, with the real components) and put into the components (`UiIcon` default 16, `UiIconButton`, `UiListRow` and `UiTabStrip` at 16, the icon tab's lines 16 wide), and into the entries `tab`, `list-row`, `icon-button` and `icon-style`. What it costs: the formula of the size scale (content 14) no longer describes the icon; the margin around a 16 icon is 3 in a 22 well; the tab research's 14 (round 27) is replaced; 16 draws heavier than 14 at the same optical size; `metrics.json` (eight sizes) and the 69 `NotchGlyph` uses go to 16 and 20 on migration; not looked at on the laptop at scale 1.25.
