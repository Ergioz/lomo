---
id = "session-dots"
name = "Session dots"
tier = "atoms"
status = "adopted"
tokens = ["space.6", "color.accent", "color.softTrack"]
component = "UiSessionDots"
specimen = "SessionDots"
grounds = ["softCard"]
---
# Session dots: one 4px dot per step of a short cycle, the one in progress a 12px capsule (adopted 2026-12-26, option A of the session dots prototype, research session-dots.md).

Says where one is in a cycle of a few equal steps (the focus sessions before a long break). It does not show how far the current step has run: a ring gauge or a progress bar does that.

## Follows
- Carousel: the page indicator's shape (4 high, a 12 wide `accent` capsule for the current item).
- Spacing: `6` between dots.

## Imposes
- Done: a 4px `accent` dot. In progress: a 12 x 4 `accent` capsule. To come: a 4px `softTrack` dot. Between two steps no capsule is drawn.
- The step in progress is told by its length, not by colour alone. No outline, no ring.
- Not interactive.
- The `softTrack` dots are under 3:1 against the card (1.25 to 1.67, measured in `stacked-bar`): accepted here, the number of steps is not the thing that must be read.

## Drift
- `IslandClockWellbeing.qml` still draws 8px dots with 1.5px rings. Not migrated.

## Snippet
```qml
UiSessionDots { theme: theme; total: 4; done: 1; running: true }
```
