---
id = "icon-bar"
name = "Icon bar"
tier = "controls"
status = "adopted"
tokens = ["size.large", "space.3", "radius.control", "icon.bar", "color.softDeep", "color.softAccent"]
component = "UiIconBar"
specimen = "IconBars"
grounds = ["softCard"]
---
# Icon bar: a flat `38px` `softDeep` track (`r6`) holding `32px` segments (`r4`, `gap: 3`) with `20px` `UiIcon`s, matching `segmented-control` tone states (adopted 2026-12-23, option A of the icon-bar prototype, research icon-bar.md).

Row of related icon actions (media transport, quick actions) inside one shared track. Each segment is an independent action that can be highlighted, toggled, or unavailable.

## Follows
- Size scale: track `38` (large), derived segments `32` (`38 - 2*3`).
- Radius: notch control `6` on the track, floor `4` on the segments.
- Icon size: `20` for every glyph inside the `38px` bar.
- Segmented control: `softDeep` track, `gap: 3`, `softAccent` highlight (`softAccentFill` when current), `softHover` current on unselected segments, no border and no line.
- Interaction states: unavailable is `0.5` opacity; pressed is `0.98` scale + `10% fg` layer (`120 ms OutCubic`).

## Imposes
- No track gradient, no `1px softBorder`, and no `1.5px accent` focus ring.
- Every icon uses `20px` `UiIcon` (outlined Material Symbols Rounded).
- Disabled/unavailable segments use `0.5` opacity (not `0.38`).

## Drift
- `objects/uikit/qml/NotchIconBar.qml` still uses `r10`, `groupGradient`, `1px softBorder`, `r8` segments, `1.5px` focus ring, `0.38` unavailable opacity, `0.95` press scale, and mixed glyph sizes.
- `UiIconBar` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiIconBar {
    theme: theme
    items: [
        { icon: "shuffle", toggled: shuffling },
        { icon: "skip_previous" },
        { icon: "pause", highlight: true },
        { icon: "skip_next" },
        { icon: "repeat", available: false }
    ]
    onActivated: i => runAction(i)
}
```
