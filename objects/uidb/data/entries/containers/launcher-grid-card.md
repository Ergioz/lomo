---
id = "launcher-grid-card"
name = "Launcher grid card"
tier = "containers"
status = "adopted"
tokens = ["radius.inner", "space.6", "space.8", "color.sectionFill", "color.sectionCurrent"]
component = "UiLauncherCard"
specimen = "LauncherGridCards"
grounds = ["bg"]
---
# Launcher grid card: a compact `60px` horizontal row of one section (`r4`, no resting fill, `sectionCurrent` when selected) with a `38x38` `UiMediaArt` cover left, name + status middle, and a trailing dense `26px` `UiIconButton` (`tone: "accent"`) on the selected card (adopted 2026-12-23, option B of the launcher-grid-card prototype, research launcher-grid-card.md).

Shows twice as many apps vertically as the old `126px` vertical card while reusing `UiMediaArt` and `UiIconButton` with zero stretched buttons and no `1.5px` focus ring.

## Follows
- Surfaces: the list is one section (entry `surfaces`), padding 6; the cards are its rows (2026-12-26, option A of the captures, over one section per card).
- Radius: card `4` inside the section (`6`, padding 6, the floor), `UiMediaArt` `6`, dense `UiIconButton` `6`.
- Spacing: `8` inner margin and cover-to-text gap, `6` between cards in the 2-column grid and before the trailing button.
- Interaction states: selected/hovered shares `sectionCurrent`, and the selected card adds the 2px `accent` bar; no `1.5px` focus ring.

## Imposes
- Height is `60px` (`horizontal` layout), never `126px` vertical.
- Trailing action uses a single square `26px` dense `UiIconButton` (`tone: "accent"`), shown only on the selected card.
- Click / `Enter` focuses or opens the app; `Shift+Enter` opens a new window.

## Drift
- `objects/notch/notchclock/qml/IslandClockLauncher.qml` uses `UiLauncherCard` in Grid and List (migrated 2026-12-25); its remaining gaps are in `backlog.md`.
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
