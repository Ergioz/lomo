# Research: the "Last 8 weeks" strip of Screen time (which week is shown, which is this one), one section per round.

Feeds a rule of `charts`. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-26): census, sources, first question

### What our code does

`IslandClockScreenTime.qml`: eight bars 40 high, 6 apart, radius 3. The chosen week is solid `accent`, this week (when not chosen) half `accent`, the rest `softTrack`; hover paints `softHover`, dimmer than the track it rests on. A click chooses; Left and Right move. The `charts` entry says radius 4, gap 3, `softAccent` bars and `accent` for the highlighted one.

### What the sources say (one search, excerpts)

- Spectrum: the selected bar stands out while the others turn grey; a focused bar gets a focus state and a tooltip.
- Royal Statistical Society: colour highlights one element.
- Visa, American Express, Massachusetts: never colour alone; add a shape, label or position.

### Candidates of prototype 1 (`week-strip`)

All but D: radius 4, gap 3, the chosen week `accent`, hover a 10 percent `fg` layer.

- A: the `charts` entry: other bars `softAccent`; a 4px dot under this week.
- B: other bars grey (`softTrack`); the same dot (Spectrum).
- C: as A, with the word Now under this week instead of the dot. Cost: 14 more height.
- D: today.

### Not verified

- Apple Screen Time's own week bars; the pages were not opened.

## Sources

- Adobe Spectrum, [Bar chart](https://spectrum.adobe.com/page/bar-chart)
- Royal Statistical Society, [Styling charts](https://royal-statistical-society.github.io/datavisguide/docs/styling.html)
- Visa, [Bar chart accessibility](https://design.visa.com/data-visualization/charts/bar-chart/accessibility/)

## Round 2 (2026-12-26): decision, A (tinted bars, dot for this week)

The user chose A: the entry `week-strip`, component `UiWeekStrip`. The prototype and its specimen are deleted.

What it costs: the unchosen bars are faint against the card (`lomo uidb contrast "week bar"`), and the strip has no keyboard focus of its own.
