# Research: setting a time of day (Start and End of the Night view's schedule), one section per round.

Feeds a future `time-stepper` entry. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-26): census, sources, first question

### What our code does

`IslandThemeNight.qml`: two 30 high `softDeep` boxes side by side, each a muted label, a text minus, the time and a text plus (22 high buttons, radius 4). Steps of 15 minutes, wrapping over midnight. The keys move between the four buttons and Space steps. No typing.

### What the sources say

- W3C ARIA APG, spinbutton: the value field can usually be edited by typing; Up and Down step, Page Up and Down step more (its example is an alarm, 1 and 10 minutes).
- Apple HIG, steppers: the value is shown beside the two buttons; steppers suit small changes, pair them with a field when large changes are likely.
- Apple HIG, pickers: a list suits medium to long lists; quarter hour intervals are a normal option.
- GNOME HIG, spin buttons: for values where the exact number matters; a text field with buttons.
- SAP Fiori (search excerpt): a time can be typed or picked, and is validated.

### Candidates of prototype 1 (`time-stepper`)

- A: a pair on one line, each two adopted icon buttons around label and time, no box (Apple stepper). Row 26.
- B: a pair of adopted dense text fields, type the time, Up and Down step 15 (W3C). Row 26. Cost: typing needs validation and a new key model.
- C: two list rows, the time and the two icon buttons at the right (adopted list row). Cost: 66 instead of 30.
- D: today.

### Not verified

- Wrap-around at midnight: none of the four pages addresses it. SAP and ServiceTitan are search excerpts.

### Questions for the next rounds

- The step (15 minutes) and a larger step.

## Sources

- W3C, [Spinbutton pattern](https://www.w3.org/WAI/ARIA/apg/patterns/spinbutton/)
- Apple HIG, [Steppers](https://developer.apple.com/design/human-interface-guidelines/steppers) and [Pickers](https://developer.apple.com/design/human-interface-guidelines/pickers)
- GNOME HIG, [Spin buttons](https://developer.gnome.org/hig/patterns/controls/spin-buttons.html)
- SAP Fiori, [Time picker](https://www.sap.com/design-system/fiori-design-web/v1-154/ui-elements/time-picker/usage)

## Round 2 (2026-12-26): decision, A (two steppers in a line)

The user chose A: the entry `time-stepper`, component `UiTimeStepper`. The prototype and its specimen are deleted.

What it costs: no way to type a time, so a time off the quarter hours cannot be set here.

## Extended to any stepped value (2026-12-26)

The user chose to reuse the stepper for the numeric steppers of the Focus rules, two per line, over a stepper of their own. The atom keeps its name.
