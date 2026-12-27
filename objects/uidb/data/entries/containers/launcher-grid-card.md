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
- The cards of the window strip under the list are 38 high, side by side (2026-12-27, option A of the captures, over a column and over 46).
- The List view draws the same card as a row (`row: true`): 38 high (a row of two lines, entry `size-scale`), a 30 cover, the two buttons side by side (2026-12-27, option B of the captures, over the 60 card in one column and over a 30 one-line row).
- A running app has an 8px `accent` dot on the lower right corner of its cover (2026-12-27, option B of the captures, over the status text alone and over an accent status).
- The selected card shows a square `26px` dense `UiIconButton` (`tone: "accent"`) at the right. A running app has a second one under it, `New window` (`add`), the two centred on the card with 2 between: stacked so the name keeps its width (2026-12-27, the user's variant of the captures, over side by side, over a button in the window strip and over the keys alone). About 3 is left above and below, under the spacing list's steps, accepted with the choice.
- Click / `Enter` focuses or opens the app; `Shift+Enter` opens a new window.

## Drift
- `objects/notch/notchclock/qml/IslandClockLauncher.qml` uses `UiLauncherCard` in Grid and List (migrated 2026-12-25); its remaining gaps are in `backlog.md`.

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
