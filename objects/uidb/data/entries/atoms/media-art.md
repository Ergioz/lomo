---
id = "media-art"
name = "Media art"
tier = "atoms"
status = "adopted"
tokens = ["radius.control", "icon.bar", "color.softIconWell", "color.fgMuted"]
component = "UiMediaArt"
specimen = "MediaArts"
grounds = ["softCard"]
---
# Media art: a concentric `r6` rounded cover image with a built-in flat borderless `softIconWell` + muted outlined `UiIcon` fallback when empty or loading (adopted 2026-12-23, option A of the media-art prototype, research media-art.md).

Used for album covers, theme previews, and app artwork across Media, Theme, and the idle notch chip. Never leaves a blank hole when artwork is missing.

## Follows
- Radius: concentric `6` inside a notch `softCard` (`r12`, `pad 6`); `4` for compact chips/wells.
- Icon style: outlined Material Symbols Rounded (`UiIcon`) for the empty fallback (`20px` on `48px` covers, scaling down to `10px` on micro chips).
- Flat borderless surfaces: `softIconWell` background with no `1px softBorder`.

## Imposes
- Always render the built-in `softIconWell` + muted `UiIcon` fallback when `source` is empty or still loading.
- Mask loaded artwork with a smooth `2x` DPR rounded mask matching `artRadius`.
- Do not wrap `UiMediaArt` in a caller-side ad-hoc placeholder rectangle.

## Drift
- `objects/uikit/qml/NotchMediaArt.qml` defaults to `radius: 4` and renders nothing when empty/loading.
- `UiMediaArt` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiMediaArt {
    theme: theme
    width: 48; height: 48
    source: trackArtUrl
    fallbackIcon: "music_note"
}
```
