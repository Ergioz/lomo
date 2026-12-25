---
id = "segmented-control"
name = "Segmented control"
tier = "controls"
status = "adopted"
tokens = ["size.medium", "space.3", "radius.control"]
component = "UiSegmented"
specimen = "SegmentedControl"
grounds = ["softCard"]
---
# Segmented control: a track of 30 with equal segments of 24, for a setting, a mode or a range; one on, or several on at once (adopted 2026-12-22, research tab-or-segmented.md rounds 1 to 4).

A segmented control chooses among a few options of one thing: a setting (Dark, Light), a mode (Auto, Manual), how or in what range one thing is shown (Day, Week; grid, list), or, in its multiple form, which of a few are on (the days of the week). It is not for moving between views: that is a tab (see the entry `tab`).

## Follows
- Size scale: the track is 30 (medium); the segments are the track minus 2 x 3 = 24, which is derived, not a step of the scale.
- Spacing: the well padding 3 and the gap between segments 3.
- Corner radius: track 6 in a notch card (card 12, padding 6), segments 4 (the floor).
- Interaction states: the current item is the same for the pointer and the keys; for a segment it is a soft tone only, no line (an accepted exception, see below).

## Imposes
- A track of 30 (`softDeep`) holding equal segments of 24 with a 3px gap. Width: the track fills its row, or hugs the longest label plus 12 on each side when no width is set.
- Selected segment: the `softAccent` fill and the label in accent semibold. Current item (not selected): the `softHover` tone and the label in `fg`, with no line under the label (decided 2026-12-22: the user does not want the line on a segment or on a button; a tab and a row keep it).
- The current item on the selected segment (decided 2026-12-22, option B of the prototype): the selected fill becomes the stronger `softAccentFill`, with no line. Both current-item looks of a segment are a tone only, below the 3:1 of the interaction-states rule (an unselected segment: `softHover` against the `softDeep` track 1.19:1 dark, 1.15:1 light; a selected one: 1.36:1 dark, 1.16:1 light): accepted exceptions. A keyboard user has only a faint cue: to revisit if they lose their place.
- Keyboard: the arrows move the current item and do not select; Enter or Space select (or toggle, in the multiple form). The same as the tab (decided against Apple, where the focus selects).
- Single choice: exactly one segment on. Multiple choice (several on at once, the days of the week): each segment toggles on its own. Up to seven short labels fit (a letter each).
- Use it for a setting, a mode, a range or a presentation of one thing. If choosing swaps the whole content below, it is a tab. An on or off setting is a switch, not a two-segment control.

## Drift
- The shared `NotchSegmentedControl` is 32 high (28 in dense cards) with segments of 26; it selects with the keys and has a 1.5px accent focus ring; it must become the component `UiSegmented` (`objects/uidb/qml/ui/UiSegmented.qml`, moved to the kit at migration). The icon-only variants (grid, list; moon, sun) are not drawn yet.
- Today three view switches use it and must become tabs: Focus (History, Rules), Calendar (Agenda, Day, Tasks), Weather (Now, Hourly, 7 days). The days of the week and the other choices are drawn as the pill (about 18 uses of `NotchPill` as a choice) and must become this control.
- The window's top bar uses it for Dark and Light and for the sample themes; Measures stays a pill until the switch is decided.

## Snippet
```qml
UiSegmented { width: parent.width; theme: theme; items: ["Dark", "Auto", "Light"]; currentIndex: 0; onItemSelected: i => mode = i }
UiSegmented { multi: true; items: ["M", "T", "W", "T", "F", "S", "S"]; selectedSet: days; onItemToggled: i => toggleDay(i) }
```
