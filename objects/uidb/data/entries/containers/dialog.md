---
id = "dialog"
name = "Dialog"
tier = "containers"
status = "adopted"
tokens = ["radius.root", "radius.card", "pad.root", "pad.card", "space.6", "color.bg", "color.softCard"]
component = "UiDialog"
specimen = "Dialogs"
grounds = ["softDeep"]
---
# Dialog: reuses the Window root geometry (`radius: 16`, `pad: 8`, `spacing: 6`), inner `softCard` body (`radius: 8`, `pad: 4` / text inset `8`), and trailing-aligned dense `UiButton` footer actions (adopted 2026-12-23, option A of the dialog prototype, research dialog.md).

A dialog window (Preferences, Bulk rename, confirmation prompt) follows the exact concentric chain of a regular window rather than introducing a new radius root. Title, body block and footer stay separated by `6px`.

## Follows
- Radius: Window root (`16` outer, `8` padding, `8` inner card, `4` card padding, `4` controls).
- Spacing: `6` between title, body card and footer; `6` between footer buttons.
- Button: dense `UiButton` controls (`Cancel` left of the primary / `danger` action, trailing-aligned).

## Imposes
- Never let dialog content or footer buttons abut the window edge: always keep the `8px` outer padding.
- Place dialog body text or grouped controls inside a `softCard` block (`radius: 8`), not directly on `bg`.
- Align footer actions to the trailing edge (secondary left, primary/destructive far right).

## Drift
- LibreWolf's dialogs are flat cards like its popovers: radius 12, padding 6, no inner card, buttons 30 (research `dialog.md`, B).
- Thunar Preferences (audit T7) and Bulk rename (audit T8) have `pad 0`, no `softCard` blocks, and an unthemed suggested blue help button.

## Snippet
```qml
UiDialog {
    theme: theme
    title: "Delete 3 files?"
    body: "These items will be moved to Trash."
    confirmText: "Delete"
    confirmDanger: true
    onConfirmed: deleteSelected()
}
```
