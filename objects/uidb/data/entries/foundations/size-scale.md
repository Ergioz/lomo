---
id = "size-scale"
name = "Size scale"
tier = "foundations"
status = "adopted"
tokens = ["size.compact", "size.small", "size.medium", "size.large"]
specimen = "SizeScale"
grounds = ["bg"]
---
# Size scale: the four heights of any row or control, content 14 plus twice a spacing step, one list for windows and the notch (adopted 2026-12-22, list D of the size-scale research).

Every row, button, tab, field or bar has one of four heights: 22, 26, 30 or 38 pixels. Each is the content height (14: an 11px text line or the 14px icon) plus twice one of the spacing steps 4, 6, 8 and 12. A height is therefore never a free number: it follows from the spacing list. The scale is about atoms (button, row, tab, field), not about any one app: windows (Thunar, Obsidian, LibreWolf) and the notch use the same four. Research: `data/research/size-scale.md`.

## Follows
- Spacing: inset 4, 6, 8 and 12 give 22, 26, 30 and 38. A new height needs a new spacing step first.

## Imposes
- Only these four heights for a row, control, tab, field or bar: compact 22, small 26, medium 30, large 38.
- Medium 30 is the default for anything the user operates (button, tab, toolbar item, sidebar row, list row). Small 26 is for dense places (icon wells, rows inside a card). Large 38 is for a field or bar that carries the eye (text field, icon bar, notch bar).
- Compact 22 is for things the user does not click (status bar, tooltip, hint footer). A clickable element stands at least 26 high (provisional reading).
- A well or track (padding 3) holds its content at its height minus 6: a track of 30 holds segments of 24, a track of 38 holds segments of 32. These inner heights are derived, not steps of the scale, and may be 24 (the WCAG 2.2 minimum); nothing below 24 is ever clickable.
- Segmented control: track 30, segments 24 (adopted 2026-12-22, option B of the atoms prototype). The icon bar and the text field stay 38.
- List row: 30 high, icon well 22 (inset 4), one line of text, never a second line. The right edge holds the state that must always be visible (a switch, a pill, a value). A detail (a short explanation such as "2 devices connected") appears only on the hovered and the keyboard-focused row, right after the title, 10px `fgMuted`, after a dot (title, then " · ", then the detail); the title keeps its width and the detail is cut with an ellipsis first (adopted 2026-12-22, option B). A state is a value the user must see without hovering (on or off, connected, a count); a detail is what can wait for the hover.
- A different content height (a 12 or 16px icon) keeps the height of its size and changes the padding, not the height.
- Panel header (notch, adopted 2026-12-22, option B of the panel-header prototype): 42 high, its 26 items (icon tabs, minimize, back) centred with 8 above and below, the same height as the tab strip of a window; the title block (14 bold, 10 subtitle) is centred in it.
- Containers are not controls: a header row is its item plus 2 x 8 padding (42 for a strip of 26 tabs, 46 for 30 items today), and a block is its content plus its inset. Rows with two lines of text and media heroes are a separate role ("tall row"), not decided.
- Line widths and borders are not sizes of this scale.

## Drift
- The notch's controls, fields and list rows are on the scale (2026-12-27): a row with two lines of text is 38, one line 30. A content card (battery, tray, a readout) is content plus its inset, not a step.
- Obsidian and Thunar still use 32 for about 20 controls.

## Snippet
```qml
// allowed: 22 (compact, not clickable)  26 (small)  30 (medium, default)  38 (large)
NotchButton { height: 30 }
Rectangle { height: 14 + 2 * 8 }   // content 14 + inset 8 = medium
```
