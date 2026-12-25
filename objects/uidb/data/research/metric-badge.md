# Research on non-interactive metric tag and numeric value pills inside Monitor detail views (CPU/GPU/RAM hero tag and process row value badge).

Feeds a possible `metric-badge` entry (or confirms reusing plain text / `notice` rules). Nothing here is a rule until the user adopts it. Came from the `NotchMonitorProcesses.qml` audit in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-24): census, systems, first question

### What our code does
- `objects/notch/notchbattery/qml/NotchMonitorProcesses.qml`:
  - **Hero metric tag** (`CPU` / `GPU` / `RAM` beside `10%` / `3.1 GB`): `height: 16`, `radius: 4`, `color: theme.softAccent`, `accent` bold uppercase text (`fontMicro`, `letterSpacing: 0.6`).
  - **Process row value pill** (`1.1%`, `5 ctx`, `666 MB`): `height: 20` (off the `22` compact size scale step), `radius: 4`, `color: theme.softAccent`, `accent` bold text (`fontCaption`).
- **Already adopted decisions in `uidb`**:
  - `tag.md` (Round 2, 2026-12-23): non-clickable metadata in headers uses **plain text, no container, no capsule** (option C).
  - `temp-badge.md` (Round 2, 2026-12-24): CPU/GPU temperatures in Monitor overview reuse **`UiNotice` (`6px` dot + `fgMuted` text, no capsule)**.
  - `IslandBatteryMonitor.qml`: `RAM` and `Disk` percentages (`11%`, `29%`) are plain `fgMuted` text with no chip.

### What design systems say
- **Atlassian Design System (`Badge` vs `Lozenge` vs `Tag`)**: strictly reserves `Badge` for numeric values/counts (`+25`, `1.1%`), keeping it non-interactive; warns against overusing tinted pills for static metadata labels.
- **Microsoft Fluent 2 (`Badge` / `CounterBadge`)**: subtle tint badges pair low-intensity fills with high-contrast semantic foregrounds (`>= 4.5:1` for small text) for counts/numeric metrics.
- **Material Design 3 (`Badges`)**: dots or short numeric counts attached to anchors; no general-purpose metadata pill.
- **Apple HIG / GNOME HIG**: favor plain typographic hierarchy (weight, colour, tabular numbers) over small boxed tags for static labels and numeric readouts.

### Questions, in the order to prototype (one per prototype)
1. **Should the Monitor hero metric tag (`CPU`/`GPU`/`RAM`) and process row value (`1.1%`) keep a container (`softAccent` or neutral `softDeep`, `r4`), or become plain text (matching `tag.md`)?**

### Candidates for prototype 1 (`metric-badge`)
Drawn inside a real `Monitor › CPU` hero card (`r12`, flat `softCard`) + two process rows (`r6`, `38px`, `r4` rank well, `2px` left accent bar, `22px` `r4` kill button):

- **A: Today — tinted `softAccent` pill (`r4`)** — Derived from Atlassian numeric `Badge` / Fluent subtle tint. Hero `16px` `CPU` + row `20px` `1.1%` in `softAccent` fill with `accent` bold text. Cost: introduces a tinted container atom after `tag.md` and `temp-badge.md` rejected capsules; competes with the row's `softAccent` heat fill.
- **B: Plain text (no container)** — Derived from `tag.md` decision C and Apple/GNOME minimalism. Hero `CPU` is plain `11px` `fgMuted` semibold text; row value `1.1%` is plain `fg` bold tabular text. Cost: weakest visual anchor in the right column when overlaid on the heat fill.
- **C: Neutral `softDeep` pill (`r4`)** — Derived from neutral static chip / keycap convention, reserving `accent` for active focus and heat fill. Hero `16px` `CPU` + row `20px` `1.1%` in `softDeep` fill with `fgMuted`/`fg` bold text. Cost: still adds a container atom; lower contrast against `softHover` rows.
- **D: Plain hero label + `softAccent` row value** — Drops the box on `CPU` (matching `IslandBatteryMonitor` card headers) while keeping the `softAccent` `r4` numeric pill on rows for fast vertical scanning. Cost: two different treatments inside the same view.

### Not verified
- Exact WCAG contrast of `accent` text on `softAccent` (`CPU` / `1.1%`) across all 6 sample palettes (Ocean, Ember, Forest — dark and light).
- Exact height alignment (`20px` vs `22px` compact step of `size-scale.md`) if a container pill is adopted.

### Sources
- Atlassian Design System — Badge: https://atlassian.design/components/badge/examples
- Microsoft Fluent 2 — Badge: https://fluent2.microsoft.design/components/web/react/badge/usage
- Material Design 3 — Badges: https://m3.material.io/components/badges/overview
- Apple HIG — Labels: https://developer.apple.com/design/human-interface-guidelines/labels
- `objects/uidb/data/research/tag.md` (Round 2 decision: plain text)
- `objects/uidb/data/research/temp-badge.md` (Round 2 decision: `UiNotice`)

## Round 2 (2026-12-24): decision, B (plain text, no container)

The user chose **B (plain text, no container)**:
- Hero metric tag (`CPU` / `GPU` / `RAM`) uses plain `11px` `Font.DemiBold` `fgMuted` text (`letterSpacing: 0`, no box, no `softAccent`).
- Process row value (`1.1%`, `5 ctx`, `666 MB`) uses plain `fontCaption` `Font.Bold` `fg` text (no box, no off-scale `height: 20`).
- Matches `tag.md` (Round 2, plain text), `temp-badge.md` (Round 2, no capsule), and `notice.md`, keeping `accent` reserved for active focus, sparklines, and heat fills.

Applied to `objects/notch/notchbattery/qml/NotchMonitorProcesses.qml`. Deleted the closed prototype (`data/prototypes/metric-badge.md` and `qml/prototypes/MetricBadgeShapes.qml`). No new `uidb` atom is created.

What it costs: slightly less visual punch around the numeric value over the row's heat fill compared to option A.
