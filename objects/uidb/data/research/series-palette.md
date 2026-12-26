# Research: the colours of the segments of a stacked bar (the Monitor RAM bar and the Storage bar): what our code does, how far apart the colours are, what the systems say, and the question to prototype (living document, one section per round).

Feeds a possible `chart-series` entry (or an extension of `charts` and of the future segmented bar). Nothing here is a rule until the user adopts it. It comes from the backlog line "categorical series palette for stacked bars".

## Round 1 (2026-12-26): census, measure, systems, first question

### What our code does

- `NotchMonitorProcesses.qml` (`ramBarTrack`, RAM): 6 high, radius 3, `softTrack` track, two cumulative rectangles from the left, `secondary` (App plus Cache) under `accent` (App), no gap; a dot legend with `accent`, `secondary` and `softTrack` (Free).
- `NotchMonitorDisk.qml` (`proportionalSegments`, Storage): the same bar for the four largest items, with the colours `[accent, secondary, success, warning]` in the order of size; a 2 x 2 legend of 6px dots with the name and the size.
- The colours are the theme's semantic tokens, borrowed as series: `secondary` is the Material tonal secondary (a low-chroma grey of the same hue as the accent), `success` and `warning` carry a meaning elsewhere (a connected state, a threshold in `ring-gauge` and `progress-bar`).

### What the measure says (`lomo uidb contrast series`, added to `contrast-pairs.txt`)

Contrast between neighbouring segment colours (a pair of 3:1 or more is what WCAG 1.4.11 asks of adjacent graphical objects):

| Pair | Ocean D | Ocean L | Ember D | Ember L | Forest D | Forest L |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| accent against secondary | 1.27 | 1.04 | 1.42 | 1.29 | 1.13 | 1.18 |
| accent against success | 1.08 | 1.15 | 1.14 | 1.10 | 1.30 | 1.12 |
| secondary against success | 1.37 | 1.19 | 1.25 | 1.41 | 1.47 | 1.06 |
| success against warning | 1.14 | 1.25 | 1.14 | 1.25 | 1.14 | 1.25 |

Each of the four colours is 2.9 to 13 against the track, so a segment is seen on the track; but two neighbours are 1.04 to 1.47 against each other: they differ in hue only, and `secondary` is nearly the accent's hue. In the Ocean and Forest light themes the pair accent and secondary is 1.04 and 1.18: the segments are indistinguishable in grey. The 6px legend dot has the same colours: the legend cannot tell them apart either.

A lightness ramp of the accent (the accent blended over the track at 1.0, 0.72, 0.52 and 0.36): the steps against the track measure 3.9 / 2.8 / 2.1 (dark, Ocean) and 2.8 / 2.1 / 1.6 (light, Ocean); in light the third and fourth steps are under 3:1 against the track (the last one 1.57 to 1.62).

### What the systems say

- **WCAG 1.4.11**: chart marks (bars, areas, nodes) need 3:1 against their neighbours, not 4.5; test every pair that can sit together, stacked segments included (one vendor blog); whether a thin gap between segments counts toward the 3:1 was not found (to read in the WCAG understanding document).
- **Colour is never alone** (colorblind package documentation, data.europa.eu guide): more than one way to read a category: a direct label, a legend in the order of the stack, a pattern.
- **Carbon** (IBM): categorical palettes are for categories without an inherent order; the order of the colours matters for accessibility; the palette was built computationally from the IBM colours (hex values not seen). **Okabe-Ito**: a colour-blind oriented qualitative palette; some of its colours (the yellow, the light blue) fall under 3:1 against white.
- **Material 3 and Fluent 2**: no official categorical data palette found (Material has no dedicated one; Fluent leaves series colours to the product's theme; Power BI and Kendo define their own).

Two shapes appear: **hue as the identity** (categorical, every colour a different hue at a similar lightness), and **one hue in steps of lightness** (for ordered categories). Our four segments are ordered by size, so a ramp is allowed; the colours of RAM (App, Cache) are not an order.

### Not verified

- Whether a gap between segments satisfies 1.4.11 (the sources did not say).
- The Carbon palette's values; the official Material and Fluent pages.
- Colour-blind simulation of any candidate (not run).
- The neighbour contrast of the ramp steps and of the hue steps (only their contrast against the track was measured for the ramp; none for the hues).
- That a rotation of the accent's hue in HSL keeps a similar perceived lightness (it does not exactly: HSL lightness is not perceptual; OKLCH would).

### Candidates (question: how the segments of a stacked bar differ)

The bar is the Storage bar of four items with its 2 x 2 legend (the worst case); the RAM bar is the same with two segments.

- **A: today** (`accent`, `secondary`, `success`, `warning`, no gap): the baseline. Measured above: neighbours 1.04 to 1.47.
- **B: the same colours, with a 3 px gap** (the track shows between segments, the spacing step 3): derived from the separated segments of the `segmented-bar` research. Cost: the colours still differ in hue only; a small item loses 3 px of its width.
- **C: one hue in lightness steps** (the accent at 1.0, 0.72, 0.52, 0.36 over the track): derived from the ordered categories (the size order) and from the sequential ramps of Carbon. Cost: the last steps fall under 3:1 against the track in light (1.6 to 2.1); one hue only, so no semantic colour is borrowed.
- **D: four hues at one lightness** (the accent's hue turned by 0, 90, 180 and 270 degrees, same saturation and lightness): derived from Carbon and Okabe-Ito (hue as the identity). Cost: new colours that no other element uses; HSL lightness is not perceptual, so some hues look lighter than others; not measured.

## Sources

- WCAG 2.1, 1.4.11 non-text contrast (as summarised by Smashing Magazine): https://www.smashingmagazine.com/2024/02/accessibility-standards-empower-better-chart-visual-design
- data.europa.eu, accessible colour palettes: https://data.europa.eu/apps/data-visualisation-guide/accessible-colour-palettes
- data.europa.eu, colour for categories: https://data.europa.eu/apps/data-visualisation-guide/colour-for-categories
- Carbon, colour palettes for data visualisation: https://carbondesignsystem.com/data-visualization/color-palettes/
- Carbon, palettes and accessibility (Medium): https://medium.com/carbondesign/color-palettes-and-accessibility-features-for-data-visualization-7869f4874fca
- Matplotlib, Okabe-Ito sequence: https://matplotlib.org/3.11.0/release/next_whats_new/okabe_ito_colormap.html
- Adobe Spectrum, colour for data visualisation: https://spectrum.adobe.com/page/color-for-data-visualization

## Round 2 (2026-12-26): the user chose D; the numbers of D

The user chose **D: four hues at one lightness**. To build it the theme got four tokens (`series1` to `series4` in `NotchTheme.qml`, the accent's hue turned by 0, 90, 180 and 270 degrees in HSL, the accent's saturation and lightness) and the pairs were added to `contrast-pairs.txt`. First measure of D (`lomo uidb contrast "series"`):

| Pair | Ocean D | Ocean L | Ember D | Ember L | Forest D | Forest L |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| series 1 against 2 | 1.20 | 1.12 | 1.37 | 1.81 | 1.30 | 1.57 |
| series 2 against 3 | 1.32 | 1.27 | 1.63 | 2.03 | 1.20 | 1.03 |
| series 3 against 4 | 1.34 | 1.69 | 1.14 | 1.11 | 1.24 | 1.32 |
| series 1 on the track | 5.95 | 4.22 | 6.34 | 4.01 | 7.08 | 4.10 |
| series 2 on the track | 4.96 | 3.77 | 8.67 | 2.22 | 5.44 | 6.44 |
| series 3 on the track | 6.54 | 2.97 | 5.32 | 4.49 | 4.54 | 6.61 |
| series 4 on the track | 8.79 | 1.76 | 4.66 | 4.97 | 5.61 | 5.00 |

What this says: the hues are different to the eye, but the luminance contrast between neighbours stays 1.03 to 2.03 (about the same order as today's 1.04 to 1.47), so the 3:1 of WCAG 1.4.11 is not met by hue alone, and three colours are under 3:1 against the track in light (Ocean series 3 and 4: 2.97 and 1.76; Ember series 2: 2.22). The decision is not adopted in an entry yet: the user is asked whether to accept these numbers or to add to D a gap between segments or alternating lightness.

## Round 3 (2026-12-26): the prototype redone for D

The user asked for the prototype again with new options. Cards: **A today** (baseline), **D** as chosen, **E** D with a 3 px gap, **F** D with segments 2 and 4 moved 14 points of HSL lightness away from the card. The specimen prints the lowest neighbour contrast and the lowest contrast against the track of the theme on screen (computed in QML with the WCAG formula, checked against `lomo uidb contrast` for D). Still not verified: whether a gap counts for 1.4.11 and a colour-blind simulation.

## Round 4 (2026-12-26): decision, E

The user chose **E: D with a 3 px gap** ("the only one that really separates"). A, D and F and the prototype were deleted. Adopted in the same pass: the entry `atoms/stacked-bar.md`, the component `UiStackedBar`, the specimen `StackedBars`, and the tokens `series1` to `series4` in `NotchTheme.qml` (with the `contrast-pairs.txt` pairs). What it costs: the neighbour contrast stays 1.03 to 2.03 (WCAG 1.4.11 asks 3:1; the gap's weight for it was not verified), three series colours are under 3:1 against the track in light, and the HSL hues are not perceptually even.

## Round 5 (2026-12-26): the gap shows the track

After the adoption the user said the gaps being part of the whole bar is ugly. In the adopted bar the `softTrack` track runs under all the segments, so the grey shows in the 3 px gaps. Question: should the gaps show the card instead, so that the bar is a row of separate pills with the free rest a `softTrack` pill of its own? Prototype `stacked-bar-gap` (cards E and G); `UiStackedBar` got `separate` for it. Not researched on the web beyond round 1: the sources there (Apple Storage, Fluent stacked bar) draw one track; the separated-pills form is option A of the `segmented-bar` research. Not verified: how Apple draws the gap (the track or the ground).

## Round 6 (2026-12-26): decision on the gap, G

The user chose **G: separate pills on the card, the free rest a `softTrack` pill of its own**. E and the prototype were deleted; `UiStackedBar` lost the `separate` property and always draws it so (no track under the segments; a `free: true` segment is the `softTrack` pill). The series colours now sit on the card, not on the track: measured against `softCard` they are 2.20 to 14.56 (`series N on the card` pairs added to `contrast-pairs.txt`); two are under 3:1 in light (Ocean series 4: 2.20; Ember series 2: 2.78). The entry `stacked-bar` says so.
