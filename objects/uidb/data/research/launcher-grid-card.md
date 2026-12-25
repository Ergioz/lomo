# Research: the launcher grid card (Clock panel Launcher tab, Grid view): what our code does, rules that govern it, and the question to prototype (living document, one section per round).

Feeds a future `launcher-grid-card` entry (and `UiLauncherCard`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, rules, first question

### What our code does

- **`objects/notch/notchclock/qml/IslandClockLauncher.qml:420-482`**:
  - Two columns (`gridGap: 6`), card height **`126px`**.
  - Centered **`48x48` cover**, `12px` bold app name, `9px` muted status text (`"2 windows"`).
  - When selected/hovered: two **`24px`-tall stretched `NotchIconButton`s** (`56px` wide each, or `118px` when not running; `emphasis: true` with `accent` tint).
  - Focus/selection: `AppItemChrome` border/fill.

### Adopted rules that govern it

- **`radius.md`**: notch card **`r12`**, control **`r6`**.
- **`media-art.md`**: **`48x48` `UiMediaArt`** (`r6`, `softIconWell` fallback).
- **`icon-button.md`**: **`26x26` dense square `UiIconButton`** (never stretched `56px` or `118px`, never `24px`).
- **`interaction-states.md`**: selected/current uses **`softHover`**, no `1.5px` focus ring.
- **`spacing.md`**: `gap: 6` between cards and buttons.

### Questions, in the order to prototype (one per prototype)

1. **Card layout and action buttons**: centered vertical card (`r12`, `48px` `UiMediaArt`, square `26px` `UiIconButton`s), compact horizontal card (`r12`, cover left, text center, `UiIconButton`s trailing), centered vertical card with no action buttons (click focuses/opens, `Shift+Enter` opens new window), or today's `IslandClockLauncher` (`126px`, stretched `24x56` buttons)?

### Candidates for prototype 1 (`launcher-grid-card`)

Drawn as a 2-column grid (`312px` wide) inside a notch `bg` surface with `"Firefox"` (running, selected/hovered) and `"Obsidian"` (idle):

- **A: centered vertical (`r12`, `48px` `UiMediaArt`, square `26px` `UiIconButton`s)** — **Most uniform** with adopted rules: keeps the Grid card silhouette while fixing every sub-atom (`r12`, `UiMediaArt` `r6`, square dense `26px` `UiIconButton`s, `softHover` selection, no stretched buttons).
- **B: compact horizontal (`r12`, `60px` tall)** — Shows twice as many apps vertically using `UiMediaArt` left + text middle + square `26px` `UiIconButton`s right. Cost: visually closer to List view than a true Grid card.
- **C: centered vertical, no buttons (`r12`, `92px` tall)** — Quietest grid card; relies on click / `Enter` / `Shift+Enter` (documented in `hint-footer`). Cost: hides mouse-only "New window" button.
- **D: today (`IslandClockLauncher`, `126px`)** — Baseline: stretched `24x56` buttons with `emphasis: true`, `1.5px` focus ring.

### Not verified

- Whether `"2 windows"` + app name needs wrapping or elision on narrower `144px` columns with long names.

## Round 2 (2026-12-23): decision, B (compact horizontal `60px` card)

The user chose **B**: compact **`60px` horizontal `softCard` (`r12`)** with `38x38` `UiMediaArt` left, name + status middle, and a single square dense **`26px` `UiIconButton` (`tone: "accent"`)** trailing when selected. Selection uses `softHover` with no `1.5px` focus ring.

Created `data/entries/containers/launcher-grid-card.md` (`adopted`), `qml/ui/UiLauncherCard.qml`, and `qml/specimens/LauncherGridCards.qml`. Removed `launcher grid card` from `data/backlog.md` and deleted the prototype (`data/prototypes/launcher-grid-card.md`) and its specimen (`qml/prototypes/LauncherGridCardShapes.qml`).

What it costs: visually closer to List view than a tall Grid card, and drops the mouse-only "New window" button (`Shift+Enter` remains); traded for double vertical density.
