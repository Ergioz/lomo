# Research: the media scrubber (interactive playback progress bar in Media panel): what our code does, how it relates to `slider`, and the question to prototype (living document, one section per round).

Feeds a future `scrubber` entry (or a Media variant of `UiSlider`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, alignment with `slider`, first question

### What our code does

- **Media scrubber** (`objects/notch/notchmedia/qml/NotchScrubber.qml`):
  - Row height `18` (off `size-scale`), elapsed/remaining tabular timestamps (`10px` `fgMuted`, `40px` wide each).
  - Track: `4px` at rest, widens to `6px` on hover/focus/drag; `softTrack` background with **`accent -> secondary` horizontal gradient**.
  - Thumb: hidden at rest, appears as a **`10px` white `knob` circle** on hover/focus/drag (with a `1px` border in light mode).
  - Focus: **`1.5px accent` ring** bleeding `4px` outside (`anchors.margins: -4`).
  - Paused fill dims to `0.6` opacity; non-seekable dims to `0.5`.

### Adopted rules that govern it

- **`slider.md`** (adopted 2026-12-23, option B): flat **`10px` capsule bar** (`radius: 5`), `softTrack` + flat **`accent`** fill, **no gradient and no floating thumb**.
- **`interaction-states.md`**: no `1.5px` focus ring bleeding outside; disabled is `0.5` opacity.
- **`size-scale.md`**: `22` (compact) or `26` (small) for the control row height.

### Questions, in the order to prototype (one per prototype)

1. **Track height, fill and thumb**: reuse `UiSlider`'s flat `10px` thumb-less bar verbatim, use a slimmer `6px` bar expanding to `10px` on hover/focus (no thumb), use a `4px` flat bar with an `accent` `10px` dot on hover/focus, or today's `NotchScrubber` (`4px`→`6px` gradient + white dot + `1.5px` focus ring)?

### Candidates for prototype 1 (`scrubber`)

Drawn inside a notch `softCard` (`r12`, `pad 6`, `292px` wide) showing two states: **at rest** (`1:14` / `-2:38`) and **hovered / active** (`2:05` / `-1:47`):

- **A: flat `10px` bar, no thumb (matches `UiSlider`)** — Most consistent with what is already adopted: one single bar grammar across volume, brightness, and media playback. Cost: taller at rest than a traditional thin media seek bar.
- **B: `6px` rest → `10px` active, flat, no thumb** — Quieter at rest while expanding to the exact `UiSlider` `10px` bar on hover/drag. Still zero thumb and zero gradient. Cost: two heights instead of one fixed bar.
- **C: `4px` flat bar + `10px` `accent` dot on hover** — Classic slim media scrubber look, dropping the gradient and white-knob border hack. Cost: reintroduces a floating circular thumb that `slider` explicitly rejected.
- **D: today (`NotchScrubber`)** — Baseline: `4px`→`6px` `accent -> secondary` gradient, white `10px` knob on hover, `1.5px` focus ring.

### Not verified

- Whether `10px` thumb-less scrubbing feels as precise as `6px` + dot for long podcasts (>1 hour).

## Round 2 (2026-12-23): decision, B (`6px` rest → `10px` active, flat, no thumb)

The user chose **B**: flat `softTrack` + `accent` capsule bar with **no gradient and no thumb**, **`6px` high at rest** and expanding smoothly to **`10px` (matching `UiSlider`) on hover/drag** (`140 ms OutCubic`), flanked by `10px` tabular `fgMuted` timestamps.

Created `data/entries/controls/scrubber.md` (`adopted`), `qml/ui/UiScrubber.qml`, and `qml/specimens/Scrubbers.qml`. Removed `scrubber` from `data/backlog.md` and deleted the prototype (`data/prototypes/scrubber.md`) and its specimen (`qml/prototypes/ScrubberShapes.qml`).

What it costs: two track heights (`6px` vs `10px`) instead of one fixed height; accepted so playback stays visually quieter at rest while joining `UiSlider` on interaction.
