# Research: the month grid (Clock panel calendar): what our code does, rules that govern it, and the question to prototype (living document, one section per round).

Feeds a future `month-grid` entry (and `UiMonthGrid`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, rules, first question

### What our code does

- **`objects/notch/notchclock/qml/NotchMonthGrid.qml`**:
  - Title row: `24px` tall, `12px` semibold month name + `24px` `NotchIconButton` arrows (off `size-scale`: dense `UiIconButton` is `26px`).
  - Weekday row: `14px` tall, `9px` `fgMuted`.
  - Day cells: `30 x 24`, **`radius: 8`**, `today` = solid `accent` + `accentFg` bold, `selected` = `softAccent` + `accent`, `hover` = `softHover`, **`focused` = `1.5px accent` ring**.
  - Event dots: `bottomMargin: 1`, **`spacing: 2`** (off `spacing` list `3, 4, 6...`).
  - Out-of-month days: `0.35` opacity. Holidays/Sundays: `warning` text tone.

### Adopted rules that govern it

- **`size-scale.md`**: `26` (small) for dense buttons (`UiIconButton` prev/next) and day cells.
- **`radius.md`**: `r6` (notch control) or `r4` (floor) for cells inside `softCard` `r12` (`pad 6`).
- **`segmented-control.md` / `interaction-states.md`**: no `1.5px` focus ring; hover/focus share one tone (`softHover` / `softAccentFill`).
- **`spacing.md`**: `3` between dots, `4` / `6` between header and grid rows.

### Questions, in the order to prototype (one per prototype)

1. **Day cell shape and `today` cue**: flat `r6` cells (`26` high, solid `accent` today, `softAccent` selected, tone-only focus), circular `26x26` cells (`r13`, classic calendar style), flat `r6` cells where `today` uses a `2px` bottom accent line instead of a solid fill, or today's `NotchMonthGrid` (`r8`, `24px` arrows, `1.5px` focus ring)?

### Candidates for prototype 1 (`month-grid`)

Drawn inside a notch `softCard` (`r12`, `pad 6`, `256px` wide) showing December 2026 (`today = 23`, `selected = 18`, `focused/hover = 24`, event dots on `18`, `22`, `23`, `25`, holiday tint on `25` and Sundays):

- **A: flat `r6` cells (`26` high, solid `accent` today)** — **Most uniform** with adopted rules: notch control `r6`, dense `UiIconButton` `26`, tone-only focus (`softHover`), `spacing: 3` between dots.
- **B: circular `26x26` cells (`r13`)** — Classic calendar aesthetic (Material 3 / Apple / GNOME). Softer silhouette against the rectangular grid and notch controls.
- **C: flat `r6` cells + `2px` bottom line for `today`** — Quieter calendar: avoids a heavy solid `accent` block while echoing the `tab` line language.
- **D: today (`NotchMonthGrid`)** — Baseline: `r8` cells (`30x24`), `24px` arrows, `1.5px` accent focus ring, `spacing: 2` dots.

### Not verified

- Contrast of `warning` holiday text on `softCard` in light themes (`Ocean`, `Ember`, `Forest`).

## Round 2 (2026-12-23): decision, A-soft (`softAccent` today, `softHover` selected, no solid accent fill)

The user caught that a solid `accent` fill on `today` contradicted the adopted rule across `button`, `segmented-control`, `checkbox`, `icon-bar`, and `file-folder-icons`. After reviewing `A-soft` in both dark and light screenshots, the user chose **A-soft**: flat `r6` `26px` cells, dense `26px` `UiIconButton` arrows, **`today` = `softAccent` + bold `accent`**, **`selected` = `softHover` + semibold `fg`**, `spacing: 3` event dots with digits lifted `2px` when dots are present.

Created `data/entries/containers/month-grid.md` (`adopted`), `qml/ui/UiMonthGrid.qml`, and `qml/specimens/MonthGrids.qml`. Removed `month grid` from `data/backlog.md` and deleted the prototype (`data/prototypes/month-grid.md`) and its specimen (`qml/prototypes/MonthGridShapes.qml`).

What it costs: `selected` and `hover/focus` share the `softHover` fill, distinguished by `DemiBold` vs `Normal` weight; traded to avoid a solid `accent` slab.
