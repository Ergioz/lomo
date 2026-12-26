---
id = "range-bar"
name = "Range bar"
tier = "atoms"
status = "adopted"
tokens = ["color.tempCold", "color.tempCool", "color.tempMild", "color.tempWarm", "color.tempHot", "color.softTrack", "color.fg", "radius.inner"]
component = "UiRangeBar"
specimen = "RangeBars"
grounds = ["softCard"]
---
# Range bar: a day's minimum to maximum on the week's scale, 6 high on `softTrack`, one flat colour per day from its mean, `Min` and `Max` headers over the numbers and a dot for the temperature now (adopted 2026-12-26, colour C of temperature-range and a mix of C and D of range-key, research temperature-range.md).

The bar of one day in the 7 days weather view. The track runs from the lowest to the highest temperature of the week; the fill from the day's minimum to its maximum.

## Follows
- Progress bar: 6 high, radius 3, `softTrack` for what is empty, flat fill.
- Size scale: a row is 26 (dense, not clickable).

## Imposes
- One colour per bar, from the day's mean: under 5 `tempCold`, under 12 `tempCool`, under 19 `tempMild`, under 26 `tempWarm`, else `tempHot` (degrees Celsius; `theme.temperatureColor`). The scale is fixed: never relative to the week. Never a gradient, never two colours in a bar.
- The colours are only for temperature, never a state.
- A header row over the list: `Min` over the minimum column (right aligned) and `Max` over the maximum column, 10px `fgMuted`; nothing over the track.
- Today only: a 10px `fg` dot with a 2px `softCard` halo at the temperature now, kept inside the track.
- Both values are written beside every bar, so colour never carries them alone.
- Contrast on the track (`lomo uidb contrast temperature`): 3.96 to 7.69 in dark, 3.55 to 4.53 in light.

## Drift
- `IslandClockWeather.qml` still draws a flat `accent` fill, has no headers and no dot, and its rows are 28. Not migrated.
- The component is `objects/uikit/qml/ui/UiRangeBar.qml`; the colours are in `objects/uikit/qml/NotchTheme.qml`.

## Snippet
```qml
UiRangeBar {
    theme: theme
    min: day.min; max: day.max
    weekMin: lowest; weekMax: highest
    now: isToday ? temperatureNow : NaN
}
```
