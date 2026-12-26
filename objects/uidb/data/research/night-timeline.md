# Research: the night schedule bar of the Night view: how it shows which hours are on, one section per round.

Feeds a future entry (or a rule of `progress-bar`). Nothing here is a rule until the user adopts it. The bar is read-only: Start and End are set with the steppers under it.

## Round 1 (2026-12-26): census, sources, first question

### What our code does

`IslandThemeNight.qml` (`tlTrack`): a 6px bar, flat `warmMid` over the whole day, two 12px knobs at Start and End, no hours, not clickable; 0.35 opacity with Auto Schedule off. The former gradient drew warm night and cool day; flat, nothing says which side of a knob is on. The axis runs from 00:00 to 24:00, so a window such as 18:30 to 07:00 is two pieces.

### What the sources say

- A range that crosses midnight is a known case: it is either two segments or the control wraps it (Teradata, search excerpt; Habitify, search excerpt).
- 21st.dev "Time Window": the chosen window stays dominant while night hours and the current time fade into context (description only). "Day Strip": sun and moon knobs on a day and night timeline (description only).
- Apple HIG, Sliders (round 1 of `night-temperature.md`): labelling the ends, or periodic labels, gives context to a scale.

### Candidates of prototype 1 (`night-timeline`)

All follow `progress-bar` (6px, `softTrack`, flat `accent`), 0.5 when the schedule is off.

- A: the window filled, midnight to midnight, hour labels 00 06 12 18 00. Cost: the night is two pieces; the row is 6 + 4 + labels.
- B: the window filled, noon to noon, labels 12 18 00 06 12. The night is one piece. Cost: an axis that does not start at midnight is unusual.
- C: no bar. The row already says "18:30 to 07:00" and the steppers show both. Cost: no picture of how long the night is.
- D: today.

### Not verified

- Android Bedtime and Apple Sleep schedule drawings (pages not found or without the article); no design-system rule for a read-only 24 hour schedule bar was found; the sources above are excerpts or descriptions.

### Questions for the next rounds

- A mark for the current time.
- Which hour labels, if the bar stays.

## Sources

- [Teradata, wrap around midnight](https://docs.teradata.com/r/wao6yWDRTO3uPLJKR4CHRA/H9D5EL9LxRJ75sTkeEVbiA)
- [Habitify, time of day ranges](https://intercom.help/habitify-app/en/articles/13607582-troubleshooting-why-can-t-i-set-my-exact-time-of-day-ranges)
- [21st.dev, Time Window](https://21st.dev/@ham7a311/components/time-window.md)
- [21st.dev, Day Strip](https://21st.dev/@joseestevez520/components/day-strip.md)

## Round 2 (2026-12-26): decision, A (midnight to midnight)

The user first described what they wanted (the coloured part is when the filter is on and moves with the chosen hours), which A and B both do, then chose A over B: the entry `schedule-bar`, component `UiScheduleBar`. The prototype and its specimen are deleted.

What it costs: a night that crosses midnight, the usual case, is drawn as two pieces.
