# Research: the dense list row (Thunar details view, data tables, file lists): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `dense-list-row` entry (or a `dense` variant of `UiListRow`). Nothing here is a rule until the user adopts it. Came from `.scratch/thunar/audit.md` T4.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **Thunar T4 (Details view)** (`.scratch/thunar/audit.md`): rows are **`35px` high** with a bare **`16px` icon**; the icon looks small against the vertical padding, and the header row is a flat strip off the kit's rhythm.
- **Adopted `list-row`** (`data/entries/atoms/list-row.md`): **`30px` high** (`size-scale` medium), `22px` icon well (`x: 4`), `16px` icon, `11px` title (`x: 34`), current item marked with `softHover` + `2px` round-ended left accent line.
- **Adopted `size-scale`** (`data/entries/foundations/size-scale.md`): **`26` (small)** is explicitly designated for dense places inside a card; **`30` (medium)** is the default for operable rows; **`22` (compact)** is for non-clickable headers/hints.

### What the systems say

- **Material 2 / 3 (Data tables)**: baseline row `52dp` (header `56dp`); dense/compact modes drop to **`36–40dp`** via systematic `4dp` density steps, exposing density as an explicit variant rather than forcing it globally.
- **Microsoft Fluent 2 (`DataGrid` / `Table`)**: supports `extra-small`, `small` (dense, ~`32px` in Blazor), and `medium` size variants via a `size` prop.
- **Apple HIG (`NSTableView`)**: supports `small`, `medium`, and `large` row styles; macOS tables optimize for dense text-driven scanning (compact source lists and multi-column file tables).

### Questions, in the order to prototype (one per prototype)

1. **Row height and icon well**: `26px` dense row with bare `16px` icon, `30px` row with bare `16px` icon, reuse full `30px` `UiListRow` (with `22px` well), or today's Thunar T4 (`35px`, bare `16px` icon)?
2. After height/well is chosen: column header height (`22` vs `26`) and whether alternating/zebra tint is ever allowed (probably no, flat surface + hover line).

### Candidates for prototype 1 (`dense-list-row`)

Drawn inside a `softCard` block (`r12`, `pad 6`) showing 4 file rows (`README.md`, `flake.nix`, `assets/`, `notes.txt`) with Name, Size, and Modified columns, row 2 marked `current` (`softHover` + `2px` left accent line):

- **A: `26` high, bare `16px` icon** — Principle: `size-scale` small (`26`) for high-density data tables (Thunar details view, monitor processes). Removes the `22px` well so the `16px` glyph sits balanced with `5px` vertical breathing room. Cost: tighter click/scan target than `UiListRow` (`30`).
- **B: `30` high, bare `16px` icon** — Principle: keeps one row height (`30`) across the whole UI, dropping only the well so multi-column file lists feel calmer and less boxed. Cost: `16px` icon still has `7px` top/bottom margin.
- **C: `30` high, `22` well (`UiListRow` unchanged)** — Principle: zero new atom; details views reuse `list-row` literally. Cost: repeating wells down 20+ file rows adds visual weight.
- **D: today (Thunar T4: `35` high, bare `16px` icon)** — Baseline from audit. Off the `size-scale` (`35`) with excessive empty height around a `16px` glyph.

### Not verified

- Exact GTK3 `GtkTreeView` cell padding needed in Thunar to hit `26px` or `30px` cleanly with `Google Sans Flex 11px`.
- Contrast of `fgMuted` Size/Modified columns on `softHover` in light themes.

### Sources

- Material Design 3, [Applying density](https://m3.material.io/foundations/layout/applying-layout/density)
- Microsoft Fluent 2, [Table](https://react.fluentui.dev/?path=/docs/components-table--docs)
- Apple Developer Documentation, [NSTableView.RowSizeStyle](https://developer.apple.com/documentation/appkit/nstableview/rowsizestyle)

## Round 2 (2026-12-23): decision, C (reuse `list-row` unchanged)

The user chose **C**: multi-column tables and file details views reuse `list-row` (`30` high, `22` icon well, `16px` icon) unchanged rather than introducing a separate dense row atom or dropping the well.

Updated `data/entries/atoms/list-row.md` (added the multi-column table rule and Thunar T4 under `## Drift`). Removed `dense list row` from `data/backlog.md` and deleted the prototype (`data/prototypes/dense-list-row.md`) and its specimen (`qml/prototypes/DenseListRowShapes.qml`).

What it costs: repeating `22px` icon wells carry more visual weight on long 30–50 row file lists and ~15% fewer rows fit vertically than `26px` dense rows; accepted to keep one single row grammar across the whole UI.
