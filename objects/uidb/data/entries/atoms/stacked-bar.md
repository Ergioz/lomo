---
id = "stacked-bar"
name = "Stacked bar"
tier = "atoms"
status = "adopted"
tokens = ["color.series1", "color.series2", "color.series3", "color.series4", "color.softTrack", "space.3", "radius.inner"]
component = "UiStackedBar"
specimen = "StackedBars"
grounds = ["softCard"]
---
# Stacked bar: a row of separate 6 high pills 3 px apart on the card with no track under them, the unused rest a `softTrack` pill, coloured with the four series tokens (the accent's hue turned by 0, 90, 180 and 270 degrees), with a two-column legend of 6px dots (adopted 2026-12-26, options E then G of the series-palette prototypes, research series-palette.md).

A bar that splits one whole into a few named parts (the Storage items, the RAM App and Cache) with the share of each drawn in proportion. It is not a progress bar: it has no single value and no thresholds (entry `progress-bar`).

## Follows
- Progress bar: 6 high, radius 3, the `softTrack` tone for what is empty.
- Spacing: 3 between segments (the step 3), 4 between the dot and its label, 12 between legend columns, 4 between legend rows, 8 between the bar and its legend.
- Chart colours: the series colours are theme tokens; `accent`, `secondary`, `success` and `warning` are not series (they carry meaning elsewhere).

## Imposes
- The segments are separate pills (radius 3) of the width of their share minus 3 (at least 4), with 3 between them, drawn on the card with nothing under them: the gaps are the card (decided 2026-12-26, option G: the user found a track showing in the gaps ugly, because the gaps were then part of the bar). They are never drawn on top of one another.
- The unused part of the whole is a segment of its own with `free: true`: a `softTrack` pill of its share and a `softTrack` dot in the legend (RAM: Free; Storage: the free space). A bar whose parts do not reach the whole must pass it, or the bar ends short of the card; a bar whose parts are the whole has none.
- Colours in the order of the data, `series1` to `series4`; the theme derives them from the accent: its hue turned by 0, 90, 180 and 270 degrees at the accent's saturation and lightness (HSL). At most four coloured segments; a fifth would repeat the first colour, so the owner groups the rest in "Other".
- The legend names every coloured segment (colour alone never carries the category: WCAG 1.4.1): a 6px dot in the segment's colour, then the name and, when there is one, the size, 10px `fgMuted`; two columns (three for short names); the free segment is named like the others ("Free").
- A series colour is never a state: no green for good, no yellow for warning inside a stacked bar. A bar that shows a state is a progress bar.
- Measured (`lomo uidb contrast series`, Ocean, Ember, Forest, dark and light): the lowest contrast between two neighbouring series colours is 1.03 (Forest light, series 2 against 3) and the highest 2.03; WCAG 1.4.11 asks 3:1 between adjacent graphical objects. The user accepted this (2026-12-26) in favour of the gap, which makes the segments separate and shows the card between them; whether a gap counts for 1.4.11 was not verified in the WCAG text. Against the card (where the pills now sit) the series colours are 2.20 to 14.56; two are under 3:1 in light (Ocean series 4: 2.20; Ember series 2: 2.78); the free pill (`softTrack`) is 1.25 to 1.67 against the card, like every track of the kit.

## Drift
- `NotchMonitorProcesses.qml` (`ramBarTrack`) draws the RAM bar as two overlapping rectangles (`secondary` under `accent`) with no gap and a three-dot legend in one row; `NotchMonitorDisk.qml` (`proportionalSegments`) draws the Storage bar with overlapping cumulative rectangles and `accent, secondary, success, warning`. Both become `UiStackedBar`. Not migrated.
- The series colours came from a first rule (HSL, the accent's saturation and lightness) that is not perceptual: some hues look lighter than others. OKLCH would fix that; not decided.
- No colour-blind simulation was run.
- The component is `objects/uikit/qml/ui/UiStackedBar.qml`; the tokens are in `objects/uikit/qml/NotchTheme.qml`.

## Snippet
```qml
UiStackedBar {
    theme: theme
    segments: [
        { name: "Documents", size: "98 GB", frac: 0.46 },
        { name: "Videos", size: "47 GB", frac: 0.22 },
        { name: "Free", frac: 0.32, free: true }
    ]
}
```
