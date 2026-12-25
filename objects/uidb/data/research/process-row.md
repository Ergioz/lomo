# Research on the Monitor process list row (`38px`, rank well, 2-line text, proportional heat fill, plain value readout, and hover/focus-revealed 2-click armed kill button).

Feeds a possible `process-row` entry (documenting the Monitor exception to `list-row`'s single-line rule). Nothing here is a rule until the user adopts it. Came from the `NotchMonitorProcesses.qml` audit in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-24): census, systems, first question

### What our code does
- `objects/notch/notchbattery/qml/NotchMonitorProcesses.qml` (`pRow`):
  - `height: 38` (size scale step), `radius: 6`, `softHover` on hover/focus, `2px` left `accent` bar (`danger` when armed).
  - Proportional background heat fill: `Rectangle` spanning `0..width * ratio`, `radius: 6`, `softAccent` at `0.45` opacity.
  - Rank well (`pWell`): `26×26`, `radius: 4`, `softAccent`/`accent` for `#1`, `softIconWell`/`fgMuted` for `#2+`.
  - Two-line text: process name (`fontBody` semibold `fg`) + detail (`fontMicro` `fgMuted`: `2 procs · PID 2577`).
  - Trailing plain bold value (`7.1%`, `5 ctx`, `701 MB`) — decided in `metric-badge.md` Round 2 (B).
  - Hover/focus-revealed 2-click armed kill button (`22×22` `r4` `close` → `44×22` `"Kill?"` `softDangerFill`/`danger`, `UiTooltip` `Terminate [K]`, cancelled on pointer leave / `Esc` / other key).
- **Why it does not fit `list-row`**: `list-row` (`UiListRow`) is `30px`, single-line only, with no proportional heat fill, rank well, or inline armed destructive action.

### What design systems / UX patterns say
- **Two-click inline confirmation**: avoids modal dialogs in high-density task managers; first click morphs the `close` icon into `"Kill?"` inside the row, second click executes `SIGTERM`. Cancels on pointer leave, `Esc`, or another key (`NotchArm` already handles this).
- **Proportional background fill / heat meter**: micro-visualization that lets users spot resource hogs by length without parsing every percentage.
- **Alternative meter**: a slim bottom edge bar (`2px`) separates the metric meter from the row's hover/focus surface tone (`softHover`) so the background tone remains dedicated to interaction state.
- **Rank well (`#1`, `#2`)**: helpful in top-N leaderboards, but redundant with vertical order and costs `34px` of horizontal space in a narrow notch card where process names already elide (`.quickshell-wra`, `.ghostty-wrappe`).

### Questions, in the order to prototype (one per prototype)
1. **Which composition should the Monitor process row standardize on: today (`A`), bottom `2px` meter instead of full background fill (`B`), or drop the rank well for more title width (`C`)?**

### Candidates for prototype 1 (`process-row`)
All three follow every adopted rule (`r12` card, `r6` row, `38px` height, `2px` left accent bar, plain bold value from `metric-badge.md`, `22px` `r4` kill button with `16px` `UiIcon`):

- **A: today (heat fill + rank well)** — Full-height `softAccent` (`0.45`) background fill + `26×26` `r4` rank well + 2-line text + plain bold value + 2-click armed kill button. Cost: heat fill mixes with `softHover` on focused rows; rank well eats `34px` of name width.
- **B: bottom `2px` meter + rank well** — Clean `softHover` surface reserved strictly for interaction state; proportional usage shown as a `2px` `accent` bar along the bottom edge of the row. Cost: less aggressive visual weight than a full-height fill.
- **C: heat fill, no rank well** — Drops the numeric rank square (`1`, `2`) so process names get `34px` extra width and less visual noise, while keeping the full-height proportional heat fill. Cost: loses the explicit `#1` accent highlight.

### Not verified
- Whether a `30–40ms` animation or auto-timeout is needed on armed `"Kill?"` (currently disarmed on pointer leave, `Esc`, or other key via `NotchArm`).
- Screen-reader announcement of the state-morphing kill button in Qt Quick Accessibility.

### Sources
- Apple macOS Activity Monitor (process inspection & termination): https://support.apple.com/guide/activity-monitor/
- `objects/notch/notchbattery/qml/NotchMonitorProcesses.qml`
- `objects/uidb/data/research/metric-badge.md` (Round 2 decision: plain bold value)

## Round 2 (2026-12-24): decision, C (heat fill, no rank well)

The user chose **C (heat fill, no rank well)**:
- Keeps the `38px` `r6` row, proportional `softAccent` (`0.45`) background heat fill, `2px` left `accent`/`danger` focus bar, two-line text, plain bold value readout (`metric-badge.md`), and `22px` `r4` 2-click armed kill button with `UiTooltip` (`Terminate [K]`).
- Removes the `26×26` rank well square (`pWell`), giving process names `34px` of extra horizontal room and less visual clutter (`leftMargin: 8` on the text column, on the spacing list).

Applied to `objects/notch/notchbattery/qml/NotchMonitorProcesses.qml`. Deleted the closed prototype (`data/prototypes/process-row.md` and `qml/prototypes/ProcessRowShapes.qml`).

What it costs: loses the explicit `#1` numeric accent square; vertical order conveys rank instead.
