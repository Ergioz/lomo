---
id = "select"
name = "Select"
tier = "controls"
status = "adopted"
tokens = ["size.medium", "radius.row", "icon.small", "space.4", "color.softHover", "color.fgMuted"]
component = "UiSelect"
specimen = "Selects"
grounds = ["softCard"]
---
# Select: an inline dropdown row (`AdwComboRow` style), 30 high with no inner box at rest, trailing `11px` `fgMuted` value and `16px` `expand_more` chevron (adopted 2026-12-23, option D of the select prototype, research select.md).

A select chooses one option from a list inside a settings row or preference group (`Sort by`, `Date format`, `Language`). Because it sits inside a `30px` row with no inner box at rest, it keeps forms quiet and avoids visual clutter beside buttons and switches.

## Follows
- Size scale: row height `30` (medium step).
- Icon size: `16` for `expand_more` (rotates 180° when open).
- Spacing: `4` between the value and the chevron, `6` right margin, `8` left margin.
- Interaction states: hover/focus/open share one look (`softHover` + `2px` accent left line on the whole row); pressed is `0.98` scale + `10%` `fg` layer; disabled is `0.5` opacity and skips focus.

## Imposes
- No inner trigger box or border at rest: the current value is plain `11px` `fgMuted` text followed by a `16px` `expand_more` glyph in `fgMuted`.
- The whole `30px` row is the click and keyboard target (`Space` and `Enter` open).
- When `open`, the chevron rotates 180° (150 ms `OutCubic`) and the row keeps its `softHover` + accent line highlight.

## Drift
- Obsidian (`obsidian_notch.css:1068-1120`) draws a `32px` boxed dropdown with `radius: 10px` and `--n-card-hover`.
- Thunar Preferences dialogs (audit T7) use the default `adw-gtk3` dropdown box.
- The open popup menu surface itself is not yet prototyped separately.
- `UiSelect` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiSelect { theme: theme; label: "Sort by"; value: sortOrder; onClicked: openMenu() }
```
