# Research: the colour temperature track of the Night view (2400K to 6000K): how the slider says which end is warm, one section per round.

Feeds the `slider` entry (a variant or a note). Nothing here is a rule until the user adopts it. The slider, its 10px bar, the icon well and the readout are decided (`slider.md`); only the warm-to-cool cue is open.

## Round 1 (2026-12-26): census, systems, contrast

### What our code does

`IslandThemeNight.qml`: 6px track, flat `warmMid`, 12px knob, label `Temperature` and the value (`3800K`), range 2400 to 6000 in steps of 100. The track used to be a warmDeep, warmMid, warmSoft, coolDay gradient; the flattening left no scale (backlog). The code also predates the `slider` entry (10px, no thumb).

### What the sources say

- Apple HIG, Sliders: a slider can show icons at both ends that illustrate minimum and maximum; in many cases labelling only the minimum and maximum is enough. Nothing about gradient tracks.
- KDE bug 458656: the night colour temperature slider lost its tick marks (the value beside it was enough); a maintainer had wished for a background that shows the colour itself.
- Adobe Spectrum (search excerpt only): a gradient track may convey a range, but not pick a precise colour.

### Contrast (`lomo uidb contrast "night kelvin"`, colour against `softTrack`)

| token | dark (three themes) | light |
| --- | --- | --- |
| warmDeep | 4.01 to 4.10 | 2.19 to 2.20 |
| warmMid | 6.35 to 6.50 | 1.38 |
| warmSoft | 8.67 to 8.88 | 1.01 |
| coolDay | 6.47 to 6.62 | 1.36 |

In light, every candidate that draws with these tokens is weak: `warmSoft` cannot be told from the track.

### Candidates of prototype 1 (`night-temperature`)

- A: the adopted slider (flat `accent`) plus end labels under the bar (Apple). Cost: the row grows from 30 to 42.
- B: the adopted bar, its fill in the colour of the chosen value (the principle of `range-bar`: one colour per value). Cost: says where you are, not where the ends are; weak in light.
- C: the whole bar is the warm to cool scale, a 2px `fg` line marks the value. Cost: two exceptions to `slider` (gradient, marker); weak in light.
- D: today (6px `warmMid`, 12px knob).

### Not verified

- Spectrum's page (404) and the GNOME Night Light scale (the GitLab pages refused the fetch); Windows Night Light and macOS Night Shift slider design.
- Whether 1.4.11 applies to a gradient whose value is also written as text.

### Questions for the next round

- The night schedule timeline (its own prototype, after this one).

## Sources

- Apple HIG, [Sliders](https://developer.apple.com/design/human-interface-guidelines/sliders)
- KDE, [Bug 458656](https://bugs.kde.org/show_bug.cgi?id=458656)
- Adobe Spectrum, Slider: search excerpt only, the page returned 404

## Round 2 (2026-12-26): decision, A (end labels)

The user chose A: the adopted slider, flat `accent`, with `2400K Warm` and `6000K Daylight` under the bar. It became a rule of the `slider` entry and three properties of `UiSlider` (`valueText`, `minLabel`, `maxLabel`); the prototype and its specimen are deleted.

What it costs: the row is 42 instead of 30 (off the size scale), and the bar itself no longer shows any warm or cool colour.
