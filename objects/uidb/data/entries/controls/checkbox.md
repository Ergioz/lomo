---
id = "checkbox"
name = "Checkbox"
tier = "controls"
status = "adopted"
tokens = ["size.medium", "radius.inner", "icon.micro", "color.softIconWell", "color.softAccent", "color.accent"]
component = "UiCheckbox"
specimen = "Checkboxes"
grounds = ["softCard"]
---
# Checkbox: a flat 16 x 16 box (radius 4, no border), `softIconWell` unchecked and `softAccent` with a 10px `accent` check or dash when checked or indeterminate (adopted 2026-12-23, round 2 option A of the checkbox prototype, research checkbox.md).

A checkbox toggles an independent boolean or multi-select option inside a form or dialog (`Show hidden files`, `Confirm before delete`). For an instant setting row in a panel, use `UiSwitch` instead.

## Follows
- Corner radius: `4` (the radius floor).
- Icon size: `10` (micro size) for `check` and `remove` glyphs inside the box.
- Spacing: `8` between the box and the label; row height `30` (medium step of the size scale).
- Interaction states: hover/focus shares one look (`softHover` + `2px` accent left line on the row); pressed is `0.98` scale + `10%` `fg` layer; disabled is `0.5` opacity and skips focus.

## Imposes
- Flat fill only (no hairline border, honoring kit decision 13): `softIconWell` when unchecked (`fg` 12% dark / 7.5% light), `softAccent` when checked or indeterminate.
- Active glyph: `10px` `check` (checked) or `remove` (indeterminate) in `accent`.
- Whole `30px` row is the click and keyboard target (`Space` and `Enter` toggle).
- Never use a circular checkbox (reserved for radio buttons).

## Drift
- Thunar Preferences dialogs (audit T7) use the default `adw-gtk3` bordered checkbox.
- Obsidian Markdown tasks (`obsidian.rs:214-216`) use solid `--checkbox-color: accent`.
- `UiCheckbox` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiCheckbox { theme: theme; label: "Show hidden files"; checked: showHidden; onToggled: v => showHidden = v }
```
