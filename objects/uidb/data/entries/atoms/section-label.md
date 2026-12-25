---
id = "section-label"
name = "Section label"
tier = "atoms"
status = "adopted"
tokens = ["space.4", "space.12", "color.fgMuted"]
component = "UiSectionLabel"
specimen = "SectionLabels"
grounds = ["softCard"]
---
# Section label: a small sentence-case heading above a group of rows or rules, 11px semibold `fgMuted`, no tracking (adopted 2026-12-23, option B of the section-label prototype, research section-label.md).

A section label names a group of related items (`Places`, `Devices`, `Follows`, `Imposes`). It is quiet and scannable without competing with the rows beneath it, and avoids forced uppercase for natural reading and localization (Material 3 / Fluent 2 / GNOME HIG principle).

## Follows
- Spacing: `4` between the label and its first item, `12` between groups.
- Colour: `fgMuted` by default (7.51:1 dark, 5.98:1 light on Ocean `softCard`).

## Imposes
- Typography: `11px`, semibold (`Font.DemiBold`), sentence case (never forced uppercase), letter-spacing `0`.
- Colour: `fgMuted` by default; `accent` only for an optional single page-level caption.
- Not interactive: no hover, no click, no focus.

## Drift
- `objects/uikit/qml/NotchSectionLabel.qml` still draws `9px` bold uppercase with `letterSpacing: 1.0`.
- Thunar sidebar category rows (audit T1) are `14px` bold `fg`; GTK3 tree-row styling needs checking on the exact version installed.
- `UiSectionLabel` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiSectionLabel { x: 6; theme: theme; text: "Places" }
```
