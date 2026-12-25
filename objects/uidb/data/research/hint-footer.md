# Research: hint footer and keycap (collapsible keyboard shortcut bar in notch panels): what our code does, how it aligns with adopted rules, and the question to prototype (living document, one section per round).

Feeds a future `hint-footer` entry (and `UiHintFooter` / `UiKeycap`). Nothing here is a rule until the user adopts it. Came from the notch inventory in `objects/uidb/data/backlog.md`.

## Round 1 (2026-12-23): census, rules, first question

### What our code does

- **`NotchKeycap.qml`**: `16px` (`compact`) or `18px` high, **`radius: 5` or `6`**, `color: theme.softDeep`, **`border.width: 1` (`softBorder`)**, `9px` bold `fgMuted` label (`letterSpacing: 0.3`).
- **`NotchHintFooter.qml`**:
  - Top `1px` hairline (`softBorder`, `0.55` opacity).
  - Trigger bar: **`height: 20`** (off `size-scale`), `radius: 6`, `13px` `chevron_down` (now `16px`).
  - Expanded rows: `spacing: 5` (off `spacing` list `3, 4, 6, 8`), `keyParts` joined by `"+"` with `spacing: 2`.

### Adopted rules that govern it

- **`radius.md`**: floor **`4`** for small chips/keycaps.
- **`size-scale.md`**: **`22`** (compact) for a non-primary footer/hint bar (or `26` clickable).
- **`spacing.md`**: allowed steps **`3, 4, 6, 8, 12, 16, 24`** (no `2` or `5`).
- **`icon-size.md`**: **`16`** for the chevron.
- **Flat borderless surfaces**: adopted entries (`button`, `checkbox`, `text-field`, `icon-bar`, `carousel`) drop `1px softBorder`.

### Questions, in the order to prototype (one per prototype)

1. **Keycap chrome and footer bar**: flat borderless `r4` keycaps inside a `22px` hairline-free bar (`spacing: 4/6`, `16px` chevron), plain muted text hints (no keycap boxes at all), bordered `r4` keycaps inside a `22px` bar, or today's `NotchHintFooter` + `NotchKeycap` (`1px` hairline, `20px` bar, `13px` chevron, `r5` bordered keycaps)?

### Candidates for prototype 1 (`hint-footer`)

Drawn inside a notch `softCard` (`r12`, `pad 6`, `292px` wide) in the **expanded** state with the trigger row (`? Hide shortcuts`) and 2 shortcut rows (`Enter Focus`, `Esc Close`, `Tab Window`, `Ctrl+G View`):

- **A: flat borderless `r4` keycaps + `22px` bar, no hairline** — **Most uniform** with adopted rules: floor `r4`, flat `softDeep` keycaps (no border), `size-scale` `22` bar, `spacing` steps `3/4/6`, `16px` chevron.
- **B: plain text hints (no keycap chips)** — Quietest possible footer; relies on bold `fg` key text + muted action label. Cost: weaker visual separation between key name and description.
- **C: bordered `r4` keycaps + `22px` bar, no hairline** — Keeps tactile keycap outline while aligning height (`22`), radius (`4`), spacing (`3/4/6`), and chevron (`16px`). Cost: keeps `1px softBorder` that every other adopted control removed.
- **D: today (`NotchHintFooter` + `NotchKeycap`)** — Baseline: `1px` top hairline, `20px` bar, `13px` chevron, `r5` bordered keycaps, `spacing: 5`.

### Not verified

- Contrast of `9px` bold `fgMuted` on `softDeep` in light themes (`Ocean`, `Ember`, `Forest`) without a border.

## Round 2 (2026-12-23): decision, A (flat borderless `r4` keycaps, `22px` bar, no hairline)

The user chose **A**: `22px` compact trigger bar with no top hairline, `16px` `expand_more` chevron, `spacing: 4/6`, and flat borderless **`r4` `softDeep` keycaps** (`16px` high, `9px` bold `fgMuted`).

Created `data/entries/atoms/hint-footer.md` (`adopted`), `qml/ui/UiHintFooter.qml`, and `qml/specimens/HintFooters.qml`. Removed `hint footer and keycap` from `data/backlog.md` and deleted the prototype (`data/prototypes/hint-footer.md`) and its specimen (`qml/prototypes/HintFooterShapes.qml`).

What it costs: keycaps rely solely on `softDeep` vs `softCard` contrast with no hairline edge; matches every other borderless atom in the database.

## Round 3 (2026-12-24): can tooltips with keycaps replace the collapsible hint footer?

Raised during the `NotchMonitorProcesses.qml` audit after exposing `keys` on `UiIconButton` so hover tooltips render `UiTooltip` keycaps (`Refresh [R]`, `Show individual PIDs [G]`, `Terminate [K]`). Question: if every control's tooltip shows its shortcut keycap, do we still need the bottom `Shortcuts` disclosure bar (`UiHintFooter` / `NotchHintFooter`)?

### Census of our own code (`objects/notch/notchbattery/qml/`)

Across `hintRows` in Battery, shortcuts split into two distinct groups:

1. **Bound to a visible icon/action control (covered by `UiTooltip` `keys:`):**
   - `NotchControlWifi.qml`: `P` (Power), `H` (Hidden network), `R` (Scan), `T` (`nmtui`).
   - `NotchControlBluetooth.qml`: `↵` (Expand actions on row).
   - `NotchControlVpn.qml`: `Q` (Quick connect/disconnect), `↵` (Cities).
   - `NotchMonitorProcesses.qml`: `G` (Group/PIDs), `R` (Refresh), `K` (Terminate).
2. **Not bound to a single hoverable button (NOT covered by hover tooltips):**
   - **Global / navigation**: `↑↓←→` Move, `⇥` Next Tab, `1-3` Tabs/Sections, `⇧+⇥` Widget, `/` Search/Filter, `Esc` Back / Close / Cancel.
   - **Row-level & expanded-drawer actions**: Bluetooth `␣` Connect/Pair, `T` Trust, `B` Block, `F` Forget; Disk `↵/→` Open, `⌫/←` Up, `O` Thunar; Services `␣/↵` Expand, `S` Start/Stop, `R` Restart; Tray `M` Menu, `K` Quit; Network `↵` Copy, `P` Ping, `C` My IP; Power `U/L/S/E/R/P` direct keys.
   - **Armed/modal confirmation states**: `K/↵ Confirm kill · Esc Cancel`, `F Confirm forget`, `␣/↵ Confirm · Esc Cancel`.

`HintFooter` is used across 17 live QML sites (`IslandBatteryPanel.qml`, `IslandBatteryControl.qml`, `IslandBatteryMonitor.qml`, `IslandBatteryPower.qml`, `NotchControlAudioList.qml`, `IslandThemePanel.qml`, `IslandThemeStudio.qml`, `IslandThemeNight.qml`, `IslandClockPanel.qml`, `IslandMediaPanel.qml`).

### What design systems and UX research say

- **Nielsen Norman Group (NN/g)** — Tooltips are *just-in-time* and *on-demand* (hover/focus only): they keep the canvas clean and work well for teaching a specific icon control's shortcut (`Save [Ctrl+S]`), but they fail when there is no pointer hover or no single element to inspect. Persistent hints support *incidental learning* at the cost of vertical space and potential noise.
  - Sources: [NN/g — Tooltips](https://www.nngroup.com/articles/tooltip-guidelines/), [NN/g — Flexibility and Efficiency of Use](https://www.nngroup.com/articles/flexibility-efficiency-heuristic/)
- **Apple HIG** — Uses tooltips for button-level shortcuts on macOS, but relies on the **menu bar** (and the hold-`⌘` overlay on iPadOS) as the global discoverable map rather than expecting users to hover every control.
  - Source: [Apple HIG — Keyboards](https://developer.apple.com/design/human-interface-guidelines/keyboards)
- **Material Design 3** — Tooltips are for concise labeling/help, not comprehensive shortcut maps; desktop/web implementations use a dedicated dialog triggered by `?` or `Ctrl+/`.
  - Source: [Material 3 — Tooltips](https://m3.material.io/components/tooltips/overview)
- **GNOME / libadwaita** — Does not put shortcut lists in persistent footers; instead provides a dedicated adaptive modal (`AdwShortcutsDialog`, replacing `GtkShortcutsWindow`, opened via `Ctrl+?` / menu) grouped by context (*General*, *Navigation*, *Content*).
  - Source: [GNOME Libadwaita — AdwShortcutsDialog](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.ShortcutsDialog.html)
- **Raycast** — Uses inline keycaps next to actionable items plus a compact contextual footer bar at the bottom for root/navigation states (`↵`, `⌘K`, `Esc`) and a progressive-disclosure action panel (`⌘K`) instead of crowding every row.
  - Source: [Raycast Manual — Action Panel](https://manual.raycast.com/command-palette)

### Consensus across sources

None of the surveyed systems rely on **hover tooltips alone** for shortcut discoverability. Tooltips and a global/contextual shortcut view solve different layers:
1. **Tooltips with keycaps** → local, pointer-driven discovery on individual controls.
2. **Collapsible footer or `?` dialog** → global navigation, non-button keys, armed states, and keyboard-first discovery.

### Candidates to decide (before changing existing pages)

- **A: Keep both (status quo, tightened)** — `UiTooltip` (`keys:`) on every icon/action button + collapsed `22px` `UiHintFooter` (`? Shortcuts`) at the bottom for navigation, non-button keys, and armed states.
  - *Cost*: `22px` vertical height per panel (plus padding) even when collapsed; slight duplication between tooltip keycap and expanded footer.
- **B: Remove the persistent footer, open a `?` overlay on demand** — Same `UiTooltip` (`keys:`) on buttons, no `22px` footer row; pressing `?` (or clicking a subtle `?` icon in the header) opens a contextual shortcuts popover/overlay matching `AdwShortcutsDialog` / M3 pattern.
  - *Cost*: saves `~26–30px` vertically on every panel, but makes navigation/armed shortcuts less visible on first open without already knowing `?`.
- **C: Remove the footer completely (tooltips only)** — Rely solely on `UiTooltip` (`keys:`) and inline keycaps (like `/` in search).
  - *Cost*: breaks keyboard-only discoverability and leaves navigation (`↑↓`, `⇥`, `1-3`, `Esc`), row keys (`T/B/F`, `O`, `S/R`), and armed confirmations undocumented.
- **D: Keep the footer, deduplicated** — Keep collapsed `UiHintFooter` (`22px`), but list *only* shortcuts not already shown on a visible button's tooltip.
  - *Cost*: slightly shorter expanded footer, but loses the single "all active keys in one place" cheat sheet when pressing `?`.

### Not verified

- Exact internal Apple HIG wording for macOS tooltip shortcut formatting (search returned summaries, not the verbatim macOS tooltip page).
- Whether `UiTooltip`'s keycap radius (`5`, `tooltip.md`) and `UiHintFooter`'s keycap radius (`4`, `hint-footer.md`) are intentionally different or drift to reconcile.
- Measured vertical space savings on the smallest live notch panel (`NotchControlAudioList`, `IslandBatteryControl`) if the `22px` footer moves to the header.

### Questions for the next round

1. Choose between **A** (keep both), **B** (move footer to `?` header icon / overlay), **C** (tooltips only), or **D** (deduplicated footer).
2. Reconcile the tooltip keycap radius (`r5` in `UiTooltip.qml`) vs footer keycap radius (`r4` in `UiHintFooter.qml`)?

## Round 4 (2026-12-24): decision, A (keep both) + keycap radius aligned to `4`

The user confirmed **A (keep both)** and aligning the keycap radius:
- Every icon-only control with a direct keyboard shortcut carries `keys:` on its `UiTooltip` / `UiIconButton` so pointer users see the keycap directly on hover.
- The collapsed `22px` `UiHintFooter` (`? Shortcuts`) stays at the bottom of every panel so keyboard navigation, non-button row actions, and armed confirmations remain discoverable.
- Reconciled `UiTooltip.qml` keycap radius from `5` to `4` to match `UiHintFooter` and the notch radius floor (`4`). Updated `data/entries/atoms/tooltip.md` and added missing `keys:` on `NotchControlWifi.qml` (`P`, `H`, `R`, `T`), `NotchControlBluetooth.qml` (`↵`), and `NotchControlVpn.qml` (`Q`, `↵`).

What it costs: `22px` height for the collapsed footer on every panel and minor overlap between button tooltips and the expanded shortcut map.
