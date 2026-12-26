---
id = "content-card"
name = "Content card"
tier = "containers"
status = "adopted"
tokens = ["radius.card", "space.6", "color.softCard", "color.softHover"]
component = "UiContentCard"
specimen = "ContentCards"
grounds = ["bg"]
---
# Content card: a panel metric/content surface (`radius: 12` in the notch), flat `softCard` at rest, `softHover` when hovered, plus the full-height `2px` left `accent` bar on keyboard focus (`interaction-states`).

Used for interactive panel cards such as Monitor (`CPU`, `GPU`, `RAM`, `DISK`, `Net & Power`, `Services`, `System Tray`), Control Center (`Volume`, `Power Profile`), Weather, Calendar, and Theme hero.

## Follows
- Corner radius: `12` in a notch panel (`24 - 12` margin); `8` in a window block.
- Spacing: `6` between sibling cards in the notch.
- Interaction states (`interaction-states.md`): pointer hover is `softHover` tone only; keyboard focus adds the `2px` `accent` bar spanning the full straight left edge (`height: Math.max(12, parent.height - 24)`, `opacity: 1.0` for direct focus, `opacity: 0.35` for outer `focusWithin` rail). Hidden until the first keyboard navigation key is pressed (`:focus-visible` rule). No `1.5px` perimeter focus ring.

## Imposes
- Rest surface: flat `softCard` (or `softAccent` for live/active hero cards). No `1px` `softBorder` outline and no `cardGradient`.
- Current item: pointer hover is flat `softHover`; keyboard focus adds the full-height `2px` left `accent` bar (`height: Math.max(12, parent.height - 24)`). No perimeter ring.
- Height is `content + 2 × inset` (not a fixed step of the control size scale).
- Superseded for notch panel pages by `surfaces` (2026-12-26): a page is one card, and its groups are recessed sections, not sibling cards.

## Drift
- Remaining sub-views (`NotchControl*`, `NotchMonitor*`, `IslandThemeStudio`, `IslandThemeNight`, `IslandClockCalendar`/`Event`/`Launcher`/`Places`/`ScreenTime`) still carry legacy `1.5px` focus rings.
- `UiContentCard` lives in `objects/uikit/qml/ui/` and can be adopted directly by `NotchCard` and panels.

## Snippet
```qml
UiContentCard {
    width: (parent.width - 6) / 2
    height: 68
    theme: theme
    current: focused || hovered
}
```
