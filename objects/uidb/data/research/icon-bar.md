# Research: the icon bar (media transport and quick icon actions in a shared track): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `icon-bar` entry (and `UiIconBar`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, rules, first question

### What our code does

- **Shared component** (`objects/uikit/qml/NotchIconBar.qml`):
  - Track: `height: 38` (already on `size-scale` large), `radius: 10` (breaks notch control `r6`), `gradient: theme.groupGradient`, **`border.width: 1` (`softBorder`)**.
  - Segments: `height: 32` (`38 - 2*3`), `radius: 8` (breaks floor `r4`), `gap: 3`, `scale: 0.95` on press (rule is `0.98` + `10% fg` layer), `opacity: 0.38` when unavailable (rule is `0.5`), **`1.5px accent` focus border**.
  - Glyphs: variable sizes (`iconBar`, `iconBarActive`, custom `glyph`). Rule in `icon-size.md`: **`20px`** inside a `38px` bar.

### Adopted rules that govern it

- **`size-scale.md`**: track `38` (large), derived segments `32` (`38 - 2*3`).
- **`icon-size.md`**: `20` for the `38px` bar.
- **`segmented-control.md`**: flat `softDeep` track (`r6`), flat segments (`r4`), gap `3`, selected `softAccent` + `accent`, hover/current `softHover` (or `softAccentFill` when selected), no focus ring.
- **`interaction-states.md`**: disabled `0.5`, pressed `0.98` + `10% fg` layer.

### Questions, in the order to prototype (one per prototype)

1. **Container and active/current cue**: flat `softDeep` track (`38`, `r6`, `r4` segments, `20px` icons) matching `UiSegmented` verbatim, loose row of `30px` `UiIconButton`s (`gap: 6`, no track), flat track with a `2px` bottom accent line on the highlighted/active segment, or today's `NotchIconBar` (`r10`, `groupGradient`, `1px softBorder`, `1.5px` focus ring)?

### Candidates for prototype 1 (`icon-bar`)

Drawn inside a notch `softCard` (`r12`, `pad 6`) as a 5-icon media transport bar (`shuffle` toggled, `skip_previous`, `pause` highlight, `skip_next`, `repeat` unavailable):

- **A: flat `softDeep` track (`38`, `r6`), `UiSegmented` tones** — Principle: exact sibling of `UiSegmented` — borderless `softDeep` track, `r4` segments, `20px` icons, `softAccent` highlight, `0.5` unavailable opacity. Zero new visual language. Cost: tone-only focus cue (same accepted exception as `UiSegmented`).
- **B: loose `UiIconButton` row (`30`, `gap: 6`, no track)** — Principle: eliminates `NotchIconBar` completely by reusing `UiIconButton`. Cost: smaller height (`30` vs `38`) and loses the grouped bar silhouette for media transport.
- **C: flat `softDeep` track (`38`, `r6`) + `2px` bottom accent line** — Principle: combines `UiSegmented` track geometry with the `2px` line language from `tab` / `text-field`. Cost: busier than A inside a compact transport bar.
- **D: today (`NotchIconBar`)** — Baseline: `r10` gradient track with `1px softBorder`, `r8` segments, `1.5px` accent focus ring, `0.38` unavailable opacity.

### Not verified

- Whether `NotchIconBar`'s `badge` sub-label (used on repeat-one) still reads cleanly with `20px` glyphs at scale `1.25`.

## Round 2 (2026-12-23): decision, A (flat `softDeep` track `38`, `r6`, `UiSegmented` tones)

The user chose **A**: exact sibling of `UiSegmented` — borderless `38px` `softDeep` track (`r6`), `32px` segments (`r4`, `gap: 3`), `20px` `UiIcon`s, `softAccent` / `softAccentFill` / `softHover` tone states, `0.5` unavailable opacity, `0.98` + `10% fg` pressed state.

Created `data/entries/controls/icon-bar.md` (`adopted`), `qml/ui/UiIconBar.qml`, and `qml/specimens/IconBars.qml`. Removed `icon bar` from `data/backlog.md` and deleted the prototype (`data/prototypes/icon-bar.md`) and its specimen (`qml/prototypes/IconBarShapes.qml`).

What it costs: tone-only focus cue on segments (same accepted exception as `segmented-control`).
