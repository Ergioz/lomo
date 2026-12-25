---
id = "launcher-grid-card"
name = "Launcher grid card"
tier = "containers"
status = "adopted"
tokens = ["radius.card", "space.6", "space.8", "color.softCard", "color.softHover"]
component = "UiLauncherCard"
specimen = "LauncherGridCards"
grounds = ["bg"]
---
# Launcher grid card: a compact `60px` horizontal `softCard` (`r12`, `softHover` when selected) with a `38x38` `UiMediaArt` cover left, name + status middle, and a trailing dense `26px` `UiIconButton` (`tone: "accent"`) on the selected card (adopted 2026-12-23, option B of the launcher-grid-card prototype, research launcher-grid-card.md).

Shows twice as many apps vertically as the old `126px` vertical card while reusing `UiMediaArt` and `UiIconButton` with zero stretched buttons and no `1.5px` focus ring.

## Follows
- Radius: notch card `12`, `UiMediaArt` `6`, dense `UiIconButton` `6`.
- Spacing: `8` inner margin and cover-to-text gap, `6` between cards in the 2-column grid and before the trailing button.
- Interaction states: selected/hovered shares `softHover`; no `1.5px` focus ring.

## Imposes
- Height is `60px` (`horizontal` layout), never `126px` vertical.
- Trailing action uses a single square `26px` dense `UiIconButton` (`tone: "accent"`), shown only on the selected card.
- Click / `Enter` focuses or opens the app; `Shift+Enter` opens a new window.

## Drift
- `objects/notch/notchclock/qml/IslandClockLauncher.qml` still uses `126px` vertical cards, stretched `24x56`/`24x118` `NotchIconButton`s with `softAccent` fill, and a `1.5px` focus ring.
- `UiLauncherCard` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiLauncherCard {
    theme: theme
    name: app.name
    status: runningCount > 0 ? runningCount + " windows" : "Not running"
    selected: isSelected
    running: runningCount > 0
    onActivated: focusOrOpen(app)
}
```
