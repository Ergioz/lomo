---
id = "schedule-bar"
name = "Schedule bar"
tier = "atoms"
status = "adopted"
tokens = ["space.4", "color.softTrack", "color.accent"]
component = "UiScheduleBar"
specimen = "ScheduleBars"
grounds = ["softCard"]
---
# Schedule bar: a read-only 24 hour bar from midnight to midnight, the hours in which something is on filled in accent, hour labels under it (adopted 2026-12-26, option A of the schedule bar prototype, research night-timeline.md).

Shows the window of a daily schedule (the Night view's Auto Schedule). It follows Start and End as they change; it is not a control: the hours are set elsewhere.

## Follows
- Progress bar: 6 high, radius 3, `softTrack` track, flat fill.
- Spacing: 4 between the bar and the labels.
- Interaction states: the schedule switched off is `enabled: false`, 0.5 opacity.

## Imposes
- The axis always starts at midnight: a window over midnight is two pieces, never a shifted axis.
- Labels `00 06 12 18 00`, 10px `fgMuted`, tabular, the two end ones inside the bar's width. The whole atom is 22 high.
- No knobs, no hover, no press, no focus.
- Measured (`lomo uidb contrast "night window"`, fill on track): 5.95 to 7.08 dark, 4.01 to 4.22 light.

- The time of day is a 2px `fg` tick, 12 high, across the bar (2026-12-27, option B of the captures, over no mark and over a dot, which would read as a handle).
- The empty track takes `theme.trackFill`, white in a light section.

## Drift
- None: the Night view uses `UiScheduleBar` (migrated 2026-12-26).

## Snippet
```qml
UiScheduleBar { width: parent.width; theme: theme; start: 1140; end: 420; enabled: scheduleAuto }
```
