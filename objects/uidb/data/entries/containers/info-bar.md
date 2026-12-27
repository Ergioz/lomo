---
id = "info-bar"
name = "Info bar"
tier = "containers"
status = "adopted"
tokens = ["size.large", "radius.card", "space.6", "space.8", "icon.small", "color.softCard"]
component = "UiInfoBar"
specimen = "InfoBars"
grounds = ["bg"]
---
# Info bar: a neutral `softCard` strip (38 high, radius 12) with a leading 16px toned icon, a short message, and an optional `UiButton` (adopted 2026-12-23, option A of the info-bar prototype, research info-bar.md).

An info bar shows a persistent contextual message inside a view (`12 items in Trash`, `Offline mode`, `Read-only folder`) without covering the window gap or introducing loud tinted strips. It sits directly above the content block, separated by the normal `6px` gap.

## Follows
- Size scale: height `38` (large step, matching a single-line bar with a `26px` dense button and `6px` padding).
- Corner radius: `12` (card radius inside a window/notch frame).
- Spacing: `6` around the bar and button right margin, `8` between icon and message and left margin.
- Icon size: `16` for the leading semantic icon (`neutral`, `accent`, `success`, `warning`, `danger`).
- Button: uses `UiButton` (`dense: true`, `26 high`).

## Imposes
- Neutral `softCard` fill only: no full-bleed background, no semantic container tint, no left stripe.
- The semantic tone lives only on the leading `16px` icon (and on the button label if the action is `danger`).
- One short message line (`11px` medium `fg`), never duplicating the button label.

## Drift
- LibreWolf's notification bars float over the top of the page instead of sitting above the content block (research `notification-bar.md`, B).
- Thunar Trash bar (audit T6) is a full-bleed rectangle with no radius or inset and plain text buttons.

## Snippet
```qml
UiInfoBar { theme: theme; icon: "delete"; tone: "danger"; message: "12 items in Trash"; actionText: "Empty"; actionDanger: true; onActionClicked: emptyTrash() }
```
