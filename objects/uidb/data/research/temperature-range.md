# Research: the day temperature range bar of the 7 days weather view: what our code does, what the sources say, and the question to prototype (living document, one section per round).

Came from the `day temperature range bar` line of `data/backlog.md` (the no-gradient pass replaced a cool-to-warm gradient with flat accent).

## Round 1 (2026-12-26): census, sources, first question

### What our code does

- `objects/notch/notchclock/qml/IslandClockWeather.qml` (7 days): seven rows 28 high (day, icon, min, a 110 x 6 `softTrack` bar, max, rain). The fill starts at the day's minimum and ends at its maximum on the week's own scale (lowest to highest of the seven days), flat `accent`.
- `progress-bar` entry: 6 high, radius 3, flat fill, never a gradient. `stacked-bar` entry: state colours are not category colours.
- The exact value is written at both ends of every bar, so colour would repeat information, never carry it alone (WCAG 1.4.1).

### What the sources say

- Apple Weather (community answers and MacRumors, not Apple documentation): the bar is the day's range on the scale of the whole forecast, coloured by temperature, blue for cold through yellow and orange for warm; MacRumors describes fixed bands (below 0, 0 to 15 degrees). Some users find it hard to read without a key.
- NASA and Datawrapper (colour scales): absolute temperature is a continuum, so a sequential scale, not a diverging one; a classed scale is for classed data.

### Measured (`lomo uidb contrast temperature`, each polarity with its own set)

- The candidate colours on `softTrack`: 3.96 to 7.69 in dark, 3.55 to 4.53 in light (WCAG 1.4.11 asks 3:1). In light the yellow has to be an olive (`#8a7100`) to reach it.

### Not verified

- No Apple HIG or other design system page on range bars was found.
- No source on stepped against continuous colour for accessibility.
- The thresholds below are a choice of this prototype, not a standard. They assume degrees Celsius; Fahrenheit would need the thresholds converted.

### Question

May the bar say the temperature with colour, and how?

- **A: today**: flat `accent`; position and length say the range, the numbers say the values. Follows every rule.
- **B: flat bands**: the bar changes colour at fixed temperatures (5, 12, 19, 26), each piece flat. No gradient. Cost: five new theme colours; a hard step inside a 6 high bar.
- **C: one colour per day**: the whole bar takes the band of the day's mean. No gradient. Cost: as B, and the colour no longer follows the ends of the bar.
- **D: gradient** (Apple): a continuous scale from the minimum's colour to the maximum's. Cost: an exception to the no-gradient rule (kit decision 13) for data, and five new colours.

Scale: fixed (the same temperature has the same colour every week), so a week inside one band has one colour.

## Round 2 (2026-12-26): C picked, but the chart is not understood

The user picked C (one colour per day) and said they do not know what the chart means. Not adopted: whether the bar stays at all comes first (it shows the day's minimum to maximum on the scale of the week's lowest and highest value, which nothing on screen says).

## Round 3 (2026-12-26): how the chart says what it is

The colour is fixed to C (one per day). The user chose to make the bar readable on its own.

### What the sources say

- Apple Weather (community answers and MacRumors): no official key; the track spans the lowest and highest of the forecast, and a white dot on Today marks the current temperature. Users ask what the bars mean, and some read the dot as the time of day.
- Range chart guidance (vendor docs and blogs): the scale covers all the minima and maxima; say in words that the bars are ranges; with every value labelled, an axis can become noise.

### Not verified

- No design system or standards page on keys for range bars was found.

### Question

What tells the reader how to read the bar?

- **A: nothing** (today). Cost: the scale is unsaid.
- **B: the week's ends** above the track. Cost: one more 22 row; two numbers without words.
- **C: column headers**: Min, "Week -1 to 14", Max. Cost: the same row, more text.
- **D: a dot for the temperature now** on Today (Apple). Cost: explains little by itself; a round data marker has no entry (backlog, chart cursor dot).

A sentence under the card title was left out: column headers say the same in place.

## Round 4 (2026-12-26): decision, C headers without the centre one, plus D

The user chose a mix: `Min` and `Max` over the number columns, **no** "Week -1 to 14" in the middle, and the dot for the temperature now on Today. With the colour of round 2 (C, one per day) this is entry `range-bar`, `UiRangeBar`, specimen `RangeBars`; the prototypes are deleted.

What it costs: nothing on screen says that the track is the week's range; five more theme colours; the thresholds are a choice, not a standard, and assume Celsius (the shell has no Fahrenheit setting).
