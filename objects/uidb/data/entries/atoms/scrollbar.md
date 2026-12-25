---
id = "scrollbar"
name = "Scrollbar"
tier = "atoms"
status = "adopted"
tokens = ["space.4", "space.12", "color.fgMuted"]
component = "UiScrollbar"
specimen = "ScrollbarSpec"
grounds = ["softCard"]
---
# Scrollbar: an auto-hiding 4px overlay thumb with no track, invisible at rest and shown on hover or scrolling (adopted 2026-12-23, option D of the scrollbar prototype, research scrollbar.md).

A scrollbar indicates position inside a scrollable panel or view without taking permanent edge space or adding visual noise at rest. It floats over the right edge of its container and fades in only when the user hovers the edge or scrolls.

## Follows
- Spacing: 4px thumb width, 12px hit area.
- Corner radius: full capsule (`width / 2` = 2px).
- Colour: `fgMuted` at `0.55` opacity when shown (no track).

## Imposes
- Auto-hide by default: opacity `0.0` at rest, fading to `0.55` in 140 ms `OutCubic` on hover or while scrolling.
- No visible track and no reserved layout gutter (overlay only).
- Visual thumb width `4px` (radius `2px`), minimum height `24px`, inside a `12px` edge hit area.
- Hidden completely (`needed: false`) when the content fits the viewport.
- Applies uniformly across QML (`UiScrollbar`), Obsidian (`::-webkit-scrollbar`), Thunar/GTK4 (`.overlay-indicator`) and LibreWolf where supported.

## Drift
- Obsidian (`obsidian_notch.css:624-637`) draws a persistent 4px thumb inside a 10px track at rest (`--n-track` → `--n-border-muted` on hover).
- QML (`lomo-shell`, `uidb`) has no scrollbar component yet; `UiScrollbar` moves to `objects/uikit/qml/` at migration.
- Thunar/GTK uses the default `adw-gtk3` overlay scrollbar; LibreWolf hides scrollbars inside menus (`scrollbar-width: none`).

## Snippet
```qml
UiScrollbar {
    theme: theme
    target: listView
    anchors.right: parent.right
    anchors.rightMargin: 2
    anchors.top: parent.top
    anchors.bottom: parent.bottom
}
```
