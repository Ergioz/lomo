# Research: the slider (Control Center volume, microphone, brightness; Theme Night/Studio): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `slider` entry (and `UiSlider`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **Shared component** (`objects/uikit/qml/NotchSlimSlider.qml`):
  - Row height `28` (off `size-scale`), left icon well `26x26`, **`radius: 8`** (breaks notch control `r6`), **`14px` icon** (now `16px`).
  - Track: `height: 6`, `radius: 3`, `softTrack` background, **`accent -> secondary` horizontal gradient** fill.
  - Thumb: `12x12` circle, `theme.knob` (white); in light mode adds a `1px` border (`withAlpha(fg, 0.4)`) so the white dot does not vanish on pale tracks.
  - Focus marker: `3x18` vertical bar bleeding `7px` outside the left edge (`leftMargin: -7`) + `softAccent` well.
  - Muted state: hides thumb, empties fill, `softDanger` well, `danger` label `"Muted"`.

### What the systems say

- **Material 3 (`Slider`)**: active track thicker (`~6dp`, `primary`) than inactive track (`~4dp`); handle is a **vertical pill** that narrows on drag/press rather than a circle; optional stop indicators and value bubble.
- **GNOME / GTK4 (`GtkScale`)**: `6px` trough (`r3`), `@accent_bg_color` flat highlight, `18x18` circular slider thumb with border/shadow.
- **Microsoft Fluent 2 (`Slider`)**: slim `4–6px` pill rail with flat brand fill, `16–20px` circular thumb, focus indicator ring around the slider.

### Questions, in the order to prototype (one per prototype)

1. **Track and thumb look**: flat `6px` `accent` track + `12px` circular thumb, thick flat capsule bar (`12px` high, thumb-less), flat `6px` `accent` track + vertical pill handle (`4x16`, Material 3 style), or today's `NotchSlimSlider` (`6px` gradient track + `12px` white knob + `r8` icon well)?
2. After track/thumb is chosen: keyboard focus cue (`2px` left line on row vs well tint), muted state, and whether Media `NotchScrubber` reuses the same track/thumb.

### Candidates for prototype 1 (`slider`)

Drawn inside a notch `softCard` (`r12`, `pad 6`, `292px` wide) showing `Volume · Headphones` at `68%` (and a muted/low row? No — keep it to one `Volume` row at `68%` plus a `Brightness` row at `32%` so both track positions are clear):

- **A: flat `6px` track + `12px` circle thumb (`accent`)** — Principle: quiet evolution of `NotchSlimSlider`; replaces the `accent -> secondary` gradient with flat `accent` (like `switch` and `tab`) and fixes the icon well to `r6` / `16px`. Cost: in light themes the white thumb still needs a subtle border or `accent` fill.
- **B: thick flat bar (`12px`), no thumb** — Principle: ultra-quiet flat fill (like a compact Control Center meter); zero floating handle, impossible to lose contrast in light mode. Cost: slightly less obvious drag affordance until hovered.
- **C: flat `6px` track + vertical pill handle (`4x16`, `accent`)** — Principle: Material 3 Expressive handle; crisp, modern, reads clearly on both dark and light themes without needing a white-dot border hack. Cost: taller handle visually cuts across the slim row.
- **D: today (`NotchSlimSlider`)** — Baseline: `6px` `accent -> secondary` gradient track, `12px` white `knob` circle, `26x26` `r8` well, `14px` icon.

### Not verified

- Contrast of `knob` on `softTrack` across all light palettes (`Ocean`, `Ember`, `Forest`) without a border.
- Whether `4x16` vertical pill handle renders crisply at scale `1.25` on the laptop.

### Sources

- Material Design 3, [Sliders — Specs](https://m3.material.io/components/sliders/specs)
- GTK 4, [GtkScale](https://docs.gtk.org/gtk4/class.Scale.html)
- Microsoft Fluent 2, [Slider](https://fluent2.microsoft.design/components/web/react/core/slider/usage)

## Round 2 (2026-12-23): decision, B (flat `10px` bar, no thumb)

The user chose **B**: a flat **`10px` capsule bar** (`radius: 5`, `softTrack` background, flat **`accent`** fill, **no thumb** and no gradient) paired with a `26x26` `r6` icon well (`16px` glyph) and tabular percentage readout (`10px` semibold).

Created `data/entries/controls/slider.md` (`adopted`), `qml/ui/UiSlider.qml`, and `qml/specimens/Sliders.qml`. Removed `slider` from `data/backlog.md` and deleted the prototype (`data/prototypes/slider.md`) and its specimen (`qml/prototypes/SliderShapes.qml`).

What it costs: slightly weaker drag affordance at rest than a floating handle; traded for a cleaner silhouette that stays equally readable in dark and light themes without a thumb border hack.

## Migration (2026-12-26)

The user asked to close the backlog line on the fill and to move the slim slider users to `UiSlider`. `NotchSlimSlider` is removed. `UiSlider` gained what the users needed: the device link (not decided by any entry, in the backlog), the 2px keyboard bar, the mute tooltip and pressed look the entry already imposed. The Control Center slider card with brightness grows from 116 to 118.
