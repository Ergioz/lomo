---
id = "radio"
name = "Radio button"
tier = "controls"
status = "adopted"
tokens = ["icon.medium", "color.softIconWell", "color.softAccent", "color.accent"]
component = "UiRadio"
specimen = "Radios"
grounds = ["softCard"]
---
# Radio button: a flat 16 circle, the pair of the checkbox, with a 6 accent dot on `softAccent` when chosen (adopted 2026-12-28, option A, research radio.md).

One choice among a few that are read as sentences, in a settings page. The owner of the rows holds which one is chosen.

## Follows
- Checkbox: the same 16, `softIconWell` at rest, `softAccent` and `accent` when on; 8 to the label.

## Imposes
- A circle is for one choice among several; a square is for a choice on its own (entry `checkbox`).
- Flat: no border and no ring.

## Drift
- LibreWolf's internal pages follow it (`objects/librewolf/css/userContent.css`).
- The notch has no case: a choice among a few short words is a segmented control there.

## Snippet
```css
input[type="radio"] { width: 16px; height: 16px; border: 0; border-radius: 50%; }
```
