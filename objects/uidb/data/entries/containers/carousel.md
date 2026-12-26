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
# Carousel: a center-hero card (`r12`) flanked by `r6` peeking neighbors (`gap: 6`, opacity `0.55`), borderless, with a dot indicator only for a short set (adopted 2026-12-23, option A without focus line, research carousel.md).

Used in Theme Studio to browse wallpaper/scheme previews. The active item holds full scale and opacity in the center; neighbors peek at both sides without overlapping, and a minimal indicator below marks position in the pool.

## Follows
- Radius: notch card `12` for the active hero, `6` for flanking peeking items (the radius rule).
- Spacing: `6` between cards, `6` between the carousel stage and the dot indicator, `6` between indicator dots.
- Interaction: borderless flat cards; peeking sides brighten on hover (`0.78` opacity) and step on click.

## Imposes
- No `1px` or `1.5px` border around the active card, and no bottom line; reached with the keys it shows the 2px `accent` bar at its left, like everything else (entry `interaction-states`).
- Neighbors sit beside the hero (`gap: 6`), never overlapping underneath it.
- A page indicator (4 high dots, a 12 wide `accent` capsule for the current one) only for a handful of items. Where the set can be long (the wallpapers of the Theme Studio) there is none (2026-12-27, option B of the captures).

## Drift
- `IslandThemeStudio.qml` follows the geometry with its own cards (images and scheme badges `UiCarousel` does not draw); `UiCarousel` is used by the specimen only.

## Snippet
```qml
UiCarousel {
    theme: theme
    items: previews
    currentIndex: activeIdx
    onSelected: idx => activeIdx = idx
}
```
