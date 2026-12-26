---
id = "panel-header"
name = "Panel header"
tier = "containers"
status = "adopted"
tokens = ["size.medium", "radius.control", "space.6", "space.8"]
component = "UiPanelHeader"
specimen = "PanelHeaders"
grounds = ["bg"]
---
# Panel header: 42 high, 26 items (UiIconButton for back/minimize, flat 2px accent line on active icon tab), no hairline borders or gradients (adopted 2026-12-23, option A of the panel-header prototype, research panel-header.md).

The header row of every notch panel (top-level with icon tabs + minimize, or drill-down with a back button). It aligns the panel chrome with a window's tab strip height (`42`), removes hairline outlines and gradients, and reuses `UiIconButton`.

## Follows
- Size scale: `42` high (`26` items centred with `8` above and below).
- Corner radius: `6` on controls inside the notch panel.
- Icon button: `UiIconButton` (`26×26`, `radius: 6`, flat `softDeep`, no border, `16px` outlined glyph).
- Interaction states: flat `accent` indicator line (`2px` active, `1px` hovered), `0.98` pressed scale + `10%` `fg` layer.

## Imposes
- Top-level header: `14px` bold title over optional `10px` medium `fgMuted` subtitle (`spacing: 0`) at left; `26×26` icon tabs (`gap: 6`) and `UiIconButton` minimize (`keyboard_arrow_up`) at right.
- Drill-down header: `UiIconButton` back (`chevron_left`) + `spacing: 8` + title/subtitle at left; right controls hidden.
- No `1px` border on back/close buttons and no gradient dash under active tabs.

- Main tabs are a rail (chosen 2026-12-26, option E of the main-bar prototype, research containers.md), no longer icons at the right of the header: `UiRail` at the left of the page card, 26px items 6 apart, 6 from the card's edge; the selected one in accent with a 2px bar. The line of the selected item follows the direction the selection moves in: vertical in the rail, which is walked up and down, horizontal under a tab (2026-12-26, over a pill and over a line under the icon). The same accent line on a current row is no clash. The header keeps back, title, subtitle and close; a sub-page has no rail. An app window's main bar follows the same rule.

- A panel with the rail is 436 wide (392 plus the 44 of the rail and its spacing), so its content keeps its width (chosen 2026-12-26).

## Drift
- The Control Center, Clock, Media and Theme panels have the rail (2026-12-26); the Obsidian and Thunar headers still draw the main tabs as icons; `UiPanelHeader` still has `tabIcons`, which no panel sets.
- `objects/uikit/qml/NotchPanelHeader.qml` is still `36` high with `30×30` buttons, `radius: 10`, `1px` border on back/close, `spacing: 1` between title and subtitle, and a gradient dash under the active tab.
- `UiPanelHeader` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiPanelHeader {
    width: parent.width
    theme: theme
    title: "Battery"
    subtitle: "82% · Discharging"
    tabIcons: ["tune", "show_chart", "power_settings_new"]
    currentIndex: tabIndex
}
```
