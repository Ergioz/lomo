---
id = "hint-footer"
name = "Hint footer and keycap"
tier = "atoms"
status = "adopted"
tokens = ["size.compact", "radius.inner", "icon.small", "space.4", "space.6", "color.softDeep", "color.fgMuted"]
component = "UiHintFooter"
specimen = "HintFooters"
grounds = ["softCard"]
---
# Hint footer and keycap: a `22px` compact collapsible bar with no hairline, `16px` rotating chevron, `spacing: 4/6`, and flat borderless `r4` `softDeep` keycaps (adopted 2026-12-23, option A of the hint-footer prototype, research hint-footer.md).

Collapsible keyboard-shortcut disclosure footer at the bottom of notch panels (Launcher, Clock, Theme). Collapsed it shows `[?] Shortcuts` with a chevron; expanded it reveals justified pairs of flat keycaps and muted labels.

## Follows
- Size scale: `22` trigger bar (compact).
- Radius: floor `4` on keycaps and trigger hover pill.
- Icon size: `16` for the `expand_more` chevron (rotates `180°`).
- Spacing: `4` between keycap and label, `6` between rows.
- Flat borderless surfaces: no `1px softBorder` on keycaps and no `1px` top hairline.

## Imposes
- Keycaps are `16px` high, `radius: 4`, `softDeep` fill, `9px` bold `fgMuted` text, no border.
- Trigger row is `22px` high (`radius: 4`), with no hairline above it.
- Expanded rows use `spacing: 6` vertically and `spacing: 4` between keycap and label.

## Drift
- `objects/uikit/qml/NotchKeycap.qml` still uses `r5`/`r6` and `1px softBorder`.
- `objects/uikit/qml/NotchHintFooter.qml` still uses a `1px` top hairline, `20px` trigger bar, `13px` chevron, and `spacing: 5` / `2`.
- `UiHintFooter` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiHintFooter {
    theme: theme
    rows: [
        [{ key: "Enter", label: "Focus" }, { key: "Esc", label: "Close" }],
        [{ key: "Tab", label: "Window" }, { key: "Ctrl+G", label: "View" }]
    ]
}
```
