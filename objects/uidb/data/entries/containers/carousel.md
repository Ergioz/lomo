---
id = "carousel"
name = "Carousel"
tier = "containers"
status = "adopted"
tokens = ["radius.card", "space.6", "color.accent", "color.fgMuted"]
component = "UiCarousel"
specimen = "Carousels"
grounds = ["bg"]
---
# Carousel: a center-hero card (`r12`) flanked by `r8` peeking neighbors (`gap: 6`, opacity `0.55`), borderless with no focus line, and a centered dot/capsule indicator below (adopted 2026-12-23, option A without focus line, research carousel.md).

Used in Theme Studio to browse wallpaper/scheme previews. The active item holds full scale and opacity in the center; neighbors peek at both sides without overlapping, and a minimal indicator below marks position in the pool.

## Follows
- Radius: notch card `12` for the active hero, `8` for flanking peeking items.
- Spacing: `6` between cards, `6` between the carousel stage and the dot indicator, `6` between indicator dots.
- Interaction: borderless flat cards; peeking sides brighten on hover (`0.78` opacity) and step on click.

## Imposes
- No `1px` or `1.5px` border around the active card, and no bottom focus line.
- Neighbors sit beside the hero (`gap: 6`), never overlapping underneath it.
- Page indicator uses `4px` high rounded dots (`12px` wide `accent` capsule for the active item, `4px` `fgMuted` at `0.4` opacity for inactive items).

## Drift
- `objects/notch/notchtheme/qml/IslandThemeStudio.qml` still uses `r14` center card with `1.5px` accent / `1px softBorder`, overlapping `r10` faded sides (`0.44`), and no page indicator.
- `UiCarousel` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiCarousel {
    theme: theme
    items: previews
    currentIndex: activeIdx
    onSelected: idx => activeIdx = idx
}
```
