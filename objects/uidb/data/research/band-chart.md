# Research: the comparison bar chart (Screen time hours and weeks, Focus 7 days): how a value is shown against a baseline, one section per round.

Feeds a rule of `charts`. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-26): census, sources, first question

### What our code does

`NotchBandChart.qml`, three users (Screen time Day: 24 slots, 56 high; Screen time Week: 7 slots, 64 high, gap 8; Focus history: 7 slots, 40 high, gap 8). A bar is up to three rectangles of radius 4: the part shared with the baseline `softAccent`, the excess solid (`moreColor`), the shortfall the other colour at 45 percent. Screen time: more is `warning`, less `success`; Focus: the reverse. Legend: 8px squares, radius 2, gap 12, 9px text. Selected slot: 1.5 accent border, the others at 0.4. Focus sessions: 4px accent underlines.

Off the decided rules: each rectangle is rounded on its own (a notch between the shared part and the band), the week gap 8 (charts: 3), legend keys (stacked bar: 6px dots), the border of the selection.

### What the sources say

- Srinivasan, Brehmer, Lee, Drucker (CHI 2018, paper read as text; 74 participants, 12 bars): charts with difference overlays serve more comparison tasks than those without, and do as well on the single tasks. Their overlay is a purple line mark offset from the bar, not a coloured band.
- Bullet graph (Stephen Few; Wikipedia, Tableau): the value is a bar, the comparative measure (a target or a previous period) a perpendicular line.
- Storytelling with Data: the previous period drawn behind, in a muted borderless grey, so that it does not dominate.
- WCAG 1.4.1: colour is not the only carrier of information.

### Questions, one per prototype, in order

1. The form of the comparison (prototype `band-chart`).
2. The tones of more and less (and what carries the direction without colour), if the form keeps them.
3. The legend.
4. The selected slot (today a 1.5 border) and keyboard focus on a slot.
5. The focus session underlines.

### Candidates of prototype 1

- A: bands (today's idea), one column rounded at its two ends.
- B: the value bar with a 2px `fg` line at the baseline.
- C: the baseline a `softTrack` bar behind, the value a narrower `accent` bar in front.
- D: today.

Grouped bars are left out: 24 pairs in 276px give bars under 5px.

### Measured (`lomo uidb contrast "band chart"`, dark / light, range over Ocean, Ember, Forest)

| Pair | Dark | Light |
| --- | --- | --- |
| excess (`warning`) on the card | 7.96-7.99 | 3.66 |
| excess on the shared part | 5.54-5.82 | 3.00-3.04 |
| shortfall ghost on the card | 2.78-2.79 | 1.84 |
| shortfall ghost on the shared part | 2.49-2.54 | 1.72-1.74 |
| baseline line (`fg`) over the bar | 11.40-11.78 | 14.19-14.47 |
| front bar (`accent`) on the back bar | 5.95-7.08 | 4.01-4.22 |

The shortfall ghost is under the 3:1 of WCAG 1.4.11 in both polarities.

### Not verified

- What Apple Screen Time or Digital Wellbeing draw for a comparison: the pages were not opened.
- The per-task numbers of the CHI paper, and whether they hold for 24 bars in 276px.
- Few's specification: read only through search excerpts and secondary pages.

## Sources

- Srinivasan et al., [What's the Difference?](https://www.microsoft.com/en-us/research/uploads/prod/2018/01/paper2869-camera-ready.pdf)
- Wikipedia, [Bullet graph](https://en.wikipedia.org/wiki/Bullet_graph)
- Tableau, [What is a bullet graph](https://tableau.com/chart/what-is-bullet-graph)
- Storytelling with Data, [The bullet graph](https://www.storytellingwithdata.com/blog/2017/5/25/the-bullet-graph)
- MDN, [Use of color](https://developer.mozilla.org/docs/Web/Accessibility/Understanding_WCAG/Perceivable/Use_of_color)

## Round 2 (2026-12-26): decision, A (bands in one column)

The user chose A: the entry `band-chart` (draft until the other questions are decided), component `UiBandChart`. The prototype, its specimen and B, C and D are deleted.

What it costs: three tones, the direction carried by colour alone until the tones question is decided, and a shortfall band under 3:1.

## Round 3 (2026-12-26): telling more from less

### What the sources say (two searches, excerpts)

- WCAG 1.4.1: colour is not the only carrier. WCAG 1.4.11: graphical objects needed to read a chart reach 3:1 against what is next to them.
- Visa: texture or another redundant cue beside colour; outlines that meet contrast on light fills.
- American Express: do not give a colour a meaning the context does not have.
- No source found on solid against hollow for increase and decrease: candidate C is a synthesis, not a documented pattern.

### Measured (`lomo uidb contrast "band chart"`, dark / light)

| Pair | Dark | Light |
| --- | --- | --- |
| solid `success` on the card | 9.11-9.14 | 4.58 |
| solid `success` on the shared part | 6.34-6.66 | 3.76-3.80 |
| `accent` on the shared part | 7.18-8.24 | 4.14-4.33 |
| `warning` against `success` | 1.14 | 1.25 |

### Candidates of prototype 2 (`band-tones`)

Tone and non-colour cue are one question: what one carries decides what the other needs.

- A: today (`warning` solid, `success` at 45 percent).
- B: both solid.
- C: `warning` solid, `success` outline (1.5).
- D: `accent` solid and `accent` outline.

### Not verified

- No colour-blind simulation was run.
- How the 1.5 outline renders on an 8.6px bar at scale 1.25.

## Sources of round 3

- W3C, [Understanding 1.4.11](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast)
- Visa, [Bar chart accessibility](https://design.visa.com/data-visualization/charts/bar-chart/accessibility/)
- American Express, [Charts](https://designinternet-qaeusw1green.americanexpress.com/guidelines/data-visualization/charts)

## Round 4 (2026-12-26): decision, B (both bands solid)

The user chose B of `band-tones`: `warning` and `success`, both solid. The prototype and its specimen are deleted.

What it costs: the two have the same lightness (1.14 to 1.25), so without colour more and less cannot be told apart in the chart (WCAG 1.4.1); only the headline arrows and the position in the legend words remain. Both bands are over 3:1 against the card and the shared part (the lowest is 3.00).

## Round 5 (2026-12-26): the legend

### What the sources say (two searches, excerpts)

- Carbon and Genesys Spark: a chart with one data category needs no legend.
- EU Data Visualisation Guide and Carbon: direct labels before a legend; a legend makes the eye go back and forth. Direct labels do not fit 24 bars.
- Below the chart is the common default (Genesys); no rule found for the wording of a comparison with a previous period.

### Candidates of prototype 3 (`band-legend`)

A today (three keys and the baseline), B two keys that name the baseline, C none (the headline says it), D two keys in the headline row.

### Not verified

- What Apple Screen Time shows as a key.
- Whether D fits the longest headline ("of 14:00-15:00 · click again to clear"): it would not, so the keys would hide while an hour is chosen.

## Sources of round 5

- [Carbon, Legends](https://carbondesignsystem.com/data-visualization/legends/)
- [Genesys Spark, Chart legend](https://spark.genesys.com/latest/spark-data/chart-legend-GGsCzkTn)
- [EU Data Visualisation Guide, Axes, grids and legends](https://data.europa.eu/apps/data-visualisation-guide/axes-grids-and-legends)

## Round 6 (2026-12-26): decision, legend B; a new doubt

The user chose B of `band-legend` (two keys, the first naming the baseline) and said that it bothers them that more and less are swapped between the two charts. That is a separate question: what the colour stands for (prototype `band-meaning`).

### What the sources say (one search, excerpts)

- Grafana and per-metric settings in dashboard tools: the colour follows good and bad, chosen for each metric, not the direction.
- A small palette applied consistently (Grafana); semantic colours only where the meaning is needed (SAP Fiori).

The sources lean to good and bad (candidate A), which is what bothers here: two charts with opposite polarity are seen one after the other.

### Candidates of prototype 4 (`band-meaning`)

A colour by judgment (today), B by direction with the state colours, C by direction in `accent` and `fgMuted`, D by judgment with the words better and worse.

### Not verified

- No system was found that says what to do when two neighbouring charts have opposite polarity.

## Sources of round 6

- Grafana, [Thresholds](https://grafana.com/docs/learning-hub/intro-to-dashboards/04-how-color-is-used-effectively/02-threshold-a-value-that-changes-a-color/)
- SAP Fiori, [Semantic colors](https://www.sap.com/design-system/fiori-design-web/v1-71/foundations/best-practices/ui-elements/how-to-use-semantic-colors)

## Round 7 (2026-12-26): decision, C (up and down, neutral)

The user chose C of `band-meaning`: `accent` is more and `fgMuted` is less, in every chart. It replaces the tones of round 4. The prototype and its specimen are deleted.

What it costs: the chart no longer says good or bad; `accent` is now also the colour of the session underlines and of the selected slot, both still to decide.

## Round 8 (2026-12-26): solid fills withdrawn; how a band is filled

The user withdrew the "both solid" of round 4: the colours must not be full. The colours of round 7 stay (`accent` more, `fgMuted` less).

### What the sources say (one search, excerpts)

- Primer: muted data colours only with an outline; the outline or the fill reaches 3:1.
- Visa: darker outlines on light chart elements.
- No source on a faint fill closed by a solid top line: candidate C comes from the line charts of the `charts` entry (2px line, flat faint fill).

### Candidates of prototype 5 (`band-fill`)

A colour at 45 percent, B 1.5 outline with no fill, C 25 percent fill with a 2px top line, D solid (kept to compare).

### Not verified

- How the 1.5 outline and the 2px line render at scale 1.25 on an 8.6px bar.

## Round 9 (2026-12-26): decision, C at 50 percent

The user chose C of `band-fill` with the fill at 50 percent instead of 25: a half-strength band closed by a 2px line in the full colour. The prototype and its specimen are deleted.

What it costs: the body of a band is under 3:1 and only the line is over it; a band of 2px or less is only the line; in a band under the baseline the line marks the baseline, not the value.

## Round 10 (2026-12-26): the top line and the corners

The user asked that the 2px line stay on the straight top edge and not run over the two curves. An hour bar is 8.6 wide, so with radius 4 the straight part is 0.6.

### What the sources say (one search, excerpts)

- No source on a cap line on a bar. Radius guidance for bars was read only as excerpts: see the reply to the user, nothing is taken as a rule.

### Candidates of prototype 6 (`band-cap`)

A radius 4 and the line on the straight part; B radius 2 for chart bars, line inset 2 (the `charts` research of round 1 allows 2 as a written exception); C square top, full line; D now.

### Not verified

- How radius 2 and a 2px line render at scale 1.25.

## Round 11 (2026-12-26): decision, C (square top)

The user chose C of `band-cap`: every bar of the chart has a square top and a rounded bottom (radius 4), and the line is the whole edge. The prototype and its specimen are deleted.

What it costs: the column is no longer rounded at its two ends, and the band chart differs from the radius 4 bars of `charts`.

## Round 12 (2026-12-26): the chosen slot

### What the sources say

- Adobe Spectrum (round of `week-strip`): the selected bar stands out while the others turn grey.
- The Data School (a Tableau critique, one search excerpt): fading everything else is too strong when the selected mark can be marked by itself.
- No source found comparing a column behind, an outline and fading.
- Interaction states (entry): a current item is a soft tone; the selected tab has a 2px line.

### Candidates of prototype 7 (`band-select`)

A today (1.5 accent border and the others at 0.4), B the others at 0.4 only, C a `softHover` column behind, D a 2px `fg` line under. Keyboard focus is the next question.

### Not verified

- What Apple Screen Time does on a chosen hour.

## Sources of round 12

- The Data School, [The (High)lights Are On](https://thedataschool.co.uk/vivian-ng/the-high-lights-are-on-but-nobodys-home)

## Round 13 (2026-12-26): decision, B (fade the others)

The user chose B of `band-select`: the chosen slot stays at full strength, the others at 0.4, no border. The prototype and its specimen are deleted.

What it costs: the rest of the day fades while a slot is chosen, and on a very short chosen bar there is little to see.

## Round 14 (2026-12-26): the hours from the keyboard

The user asked for the hours to be chosen with the keys too. No prototype: the question was behaviour, not look. Offered: A the arrows choose the hour directly, B the arrows move a cursor and Enter chooses (a second mark to draw). The user chose **A**, as the weeks of the same view already work.

What it costs: on an almost empty hour the fading says little, and the headline is what tells where one is.

## Round 15 (2026-12-26): the focus sessions

### What the sources say (one search, excerpts)

- Datawrapper and Telerik: a range highlight goes behind the data, at the back.
- Dygraphs: background shading for time ranges with a meaning; annotations can also sit on the x axis.
- No source compares a track under the axis with shading behind.

### Candidates of prototype 8 (`band-sessions`)

A today (4px accent lines), B the same in `fg`, C the track of `schedule-bar` (6 high, `softTrack` and `accent`), D a `softHover` band behind. The legend stays at two keys in all four; a third key for focus is a later question.

### Not verified

- How sessions of a few minutes look (2px wide lines).

## Sources of round 15

- Datawrapper, [Range highlights and lines](https://www.datawrapper.de/docs/range-highlights-and-lines)

## Round 16 (2026-12-26): too many things in one chart

Asked about the marks of `band-sessions`, the user answered that it is too much: either two separate charts, or another way to show the two together. The marks prototype is deleted without a choice; the question is now where the focus goes (prototype `band-focus`): A today's underlines, B a second chart of focus minutes per hour, C words only, D not in Screen time.

- One search (excerpts): a Purdue lecture says superimposed layers suit local comparisons and separate panels global ones, at the cost of area; ONS keeps the same scales across panels. An overlay is fine for one comparison target, which the baseline already is.

## Sources of round 16

- Purdue CS490, [Facet](https://www.cs.purdue.edu/CS49000-VIZ/slides/15.Facet.pdf)
- ONS, [Small multiple charts](https://service-manual.ons.gov.uk/data-visualisation/chart-types/small-multiple-charts)

## Round 17 (2026-12-26): decision, C (focus in words)

The user chose C of `band-focus`: no mark of focus on the chart; a line says the total and the times, and a chosen hour says its minutes. The entry is adopted. The prototype and its specimen are deleted, and `UiBandChart` lost its `sessions`.

What it costs: where in the day the focus fell is not seen at a glance; a day with many sessions makes a long line (to settle at migration).

## Round 18 (2026-12-26): migration

The user asked for the migration with the rule for many sessions (the times up to two, then their number). Screen time and Focus history draw `UiBandChart`; `NotchBandChart` and its gallery specimen are removed; Left and Right choose the hour and Esc clears it. The "click again to clear" words left the headline, which now says the focus of the chosen hour.
