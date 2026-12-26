---
id = "slider"
name = "Slider"
tier = "controls"
status = "adopted"
tokens = ["size.medium", "radius.control", "icon.small", "space.8", "color.softTrack", "color.accent"]
component = "UiSlider"
specimen = "Sliders"
grounds = ["softCard"]
---
# Slider: a flat `10px` capsule bar (`softTrack` + flat `accent` fill, no thumb) paired with a `26x26` `r6` icon well (`16px` glyph) and tabular percentage readout (adopted 2026-12-23, option B of the slider prototype, research slider.md).

Used for volume, microphone, brightness, and Theme Night/Studio adjustments. Dropping both the gradient and the floating thumb keeps the bar calm and equally legible in dark and light themes.

## Follows
- Size scale: `30` row height (medium), `26x26` icon well (small).
- Radius: notch control `6` on the icon well, `5` (half height) on the `10px` capsule bar.
- Icon size: `16` for the leading glyph.
- Spacing: `8` between the icon well and the label/bar column.
- Interaction states: disabled is `0.5` opacity; muted hides the fill, tints the well `softDanger` and shows `"Muted"` in `danger`.

## Imposes
- Track is `10px` high (`radius: 5`) with a flat `accent` fill on `softTrack`: no gradient and no floating thumb.
- Percentage readout uses tabular numerals (`tnum: 1`), `10px` semibold.
- A scale whose ends mean something a number does not say (colour temperature) names both ends under the bar (`minLabel`, `maxLabel`: `10px` `fgMuted`, left and right aligned with the bar) and shows the value in its unit (`valueText`); the row is then `42` (a chosen exception to the size scale: `30` + a `12` label line; decided 2026-12-26, research `night-temperature.md`). No gradient, no value-coloured fill. A plain percentage has no end labels.
- Icon well is `r6` (not `r8`) with a `16px` glyph (not `14px`).
- When `canMute` is true (interactive icon-only well), the well has a `UiTooltip` (`"Mute"` / `"Unmute"`, 500 ms pointer delay) and follows `interaction-states` pressed feedback (`0.98` scale + `10%` `fg` layer).
- Row focus uses the standard `2px` left `accent` bar (`radius: 1`), not `3px`, and does not tint the icon well `softAccent` (added 2026-12-24 during Control Center audit).

## Drift
- `objects/uikit/qml/NotchSlimSlider.qml` still uses a `6px` `accent -> secondary` gradient track, a `12px` white circular thumb, an `r8` icon well, a `14px` glyph, `leftMargin: 10`, a `3px` focus bar (`softAccent` well tint), no pressed feedback on the icon well, and no `UiTooltip` on the `Volume`/`Microphone` mute buttons.
- `IslandThemeNight.qml` uses `UiSlider` for all three sliders (migrated 2026-12-26); `IslandThemeStudio.qml` was not checked.
- `UiSlider` moves to `objects/uikit/qml/` at migration.

## Snippet
```qml
UiSlider {
    theme: theme
    icon: "volume_up"
    label: "Volume"
    value: volumeLevel
    canMute: true
    onValueEdited: v => setVolume(v)
}
```
