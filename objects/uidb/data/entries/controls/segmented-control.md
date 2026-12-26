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
- Interaction states: the current item is the same for the pointer and the keys; for a segment the pointer gives a soft tone alone and the keys add the 2px `accent` bar (2026-12-26, option A of the captures).

## Imposes
- A track of 30 (`softDeep`) holding equal segments of 24 with a 3px gap. Width: the track fills its row, or hugs the longest label plus 12 on each side when no width is set.
- Selected segment: the `softAccent` fill and the label in accent semibold. Current item (not selected): the `softHover` tone and the label in `fg`, with no line under the label; the keys add the left bar (2026-12-26, over the tone alone decided on 2026-12-22).
- The current item on the selected segment (decided 2026-12-22, option B of the prototype): the selected fill becomes the stronger `softAccentFill`, the keys add the bar there too. The pointer's looks stay a tone only.
- Keyboard: the arrows move the current item and do not select; Enter or Space select (or toggle, in the multiple form). The same as the tab (decided against Apple, where the focus selects).
- Single choice: exactly one segment on. Multiple choice (several on at once, the days of the week): each segment toggles on its own. Up to seven short labels fit (a letter each).
- Use it for a setting, a mode, a range or a presentation of one thing. If choosing swaps the whole content below, it is a tab. An on or off setting is a switch, not a two-segment control.

## Drift
- Every segmented control of the shell is `UiSegmented` (`objects/uikit/qml/ui/UiSegmented.qml`). An icon beside a label, or alone (grid, list), stays (2026-12-26, option A of the captures); the icons are still `NotchGlyph` paths until the icon migration.
- The window's top bar uses it for Dark and Light and for the sample themes; Measures stays a pill until the switch is decided.

## Snippet
```qml
UiSegmented { width: parent.width; theme: theme; items: ["Dark", "Auto", "Light"]; currentIndex: 0; onItemSelected: i => mode = i }
UiSegmented { multi: true; items: ["M", "T", "W", "T", "F", "S", "S"]; selectedSet: days; onItemToggled: i => toggleDay(i) }
```
