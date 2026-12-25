# Research: the select / dropdown control (choosing one option from a popup list inside a settings row or dialog): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `select` entry (and `UiSelect`). Nothing here is a rule until the user adopts it. Came from `.scratch/thunar/audit.md` T7 (`select`, the second half after `checkbox`).

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **Obsidian** (`objects/lomo-ctl/rs/src/targets/obsidian_notch.css:1068-1120`):
  - `appearance: base-select`, `height: 32px` (off the size scale `22, 26, 30, 38`), `padding: 0 8px 0 12px`, `border: 0`, `radius: 10px` (old scale), `background: var(--n-card-hover)`, `expand_more` icon (`rotate: 180deg` when open).
  - Picker popup: `radius: 14px`, `padding: 6px`, `box-shadow: 0 8px 24px rgba(0, 0, 0, 0.35)`.
- **QML / `lomo-shell` / `uidb`**: **0 select/dropdown components** today.
- **Thunar / GTK** (`.scratch/thunar/audit.md` T7): Preferences dialogs use the default `adw-gtk3` dropdowns.

### What the systems say

- **Apple HIG (Pop-up Button / Picker)**: displays the current choice with a trailing chevron/dual-triangle indicator; opens a menu anchored to the control.
- **GNOME / libadwaita (`AdwComboRow`)**: embeds the select directly in a list row — inline muted value at the right plus a disclosure chevron/arrow, no separate inner box at rest.
- **Microsoft Fluent 2 (Dropdown / Combobox)**: distinct trigger box (`32–36px` web density) with a trailing chevron; subtle fill/border reacting to hover and focus.
- **Material Design 3 (Exposed Dropdown Menu)**: filled tonal container or outlined container with a trailing arrow that rotates when expanded; selected item in the menu gets a tinted fill and/or checkmark.

### Questions, in the order to prototype (one per prototype)

1. **Form of the closed select trigger** inside a settings row: button-matched `softDeep` box (`30`, `r6`), `softIconWell` box (`30`, `r6`, matching `UiCheckbox`), today's Obsidian (`32`, `r10`, `softHover`), or borderless `AdwComboRow` inline text + chevron?
2. After the trigger is chosen: the open popup menu (radius, shadow/elevation, row height, selected item marker) and keyboard navigation.

### Candidates for prototype 1 (`select`)

Drawn inside a real `softCard` (radius `16`, padding `12`) with two `30px` settings rows: `Sort by` (rest, value `"Name"`) and `Date format` (hovered/current, value `"ISO 8601"`).

- **A: button-matched (`softDeep`, `30`, `r6`)** — Principle: reuses `UiButton` (`softDeep` rest → `softHover` current, `hPad: 8` left / `6` icon side, gap `4`, `16px` `expand_more` in `fgMuted`). Zero new tokens. Cost: looks close to a text button (the chevron carries the difference).
- **B: `softIconWell` fill (`30`, `r6`)** — Principle: reuses the exact flat fill adopted for `UiCheckbox` (lifts above `softCard` in dark mode instead of sinking like `softDeep`). Cost: visually heavier than a `UiButton` beside it.
- **C: today (Obsidian: `32`, `r10`, `softHover`, pad `12/8`)** — Baseline from `obsidian_notch.css`. Breaks two rules: `32` is off the size scale (`22, 26, 30, 38`) and `10` is on the old radius scale. Cost: does not align with `30px` buttons/rows.
- **D: inline row (`AdwComboRow`, no box at rest)** — Principle: GNOME libadwaita. Current value in `11px` `fgMuted` + `16px` `expand_more` right-aligned inside the row; hover lights the full row with `softHover` + `2px` accent line. Cost: only works inside a full row, less clear as a standalone form field.

### Not verified

- Exact border/fill and chevron spacing of `adw-gtk3`'s dropdown widget in Thunar.
- Whether `expand_more` or `unfold_more` (dual-chevron) reads more clearly as a value picker vs an accordion/expander.

### Sources

- Apple HIG, [Pop-up buttons](https://developer.apple.com/design/human-interface-guidelines/pop-up-buttons)
- GNOME libadwaita, [AdwComboRow](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.ComboRow.html)
- Microsoft Fluent 2, [Dropdown](https://fluent2.microsoft.design/components/web/react/core/dropdown/usage)
- Material Design 3, [Menus](https://m3.material.io/components/menus/overview)

## Round 2 (2026-12-23): decision, D (`AdwComboRow` inline row)

The user chose **D**: GNOME libadwaita **`AdwComboRow`-style inline row** — `30px` high, **no inner box at rest**, trailing `11px` `fgMuted` value + `16px` `expand_more` chevron (rotates 180° when open, gap `4`). Hover/focus/open highlights the whole row with `softHover` and a `2px` accent left line.

Created `data/entries/controls/select.md` (`adopted`), `qml/ui/UiSelect.qml`, and `qml/specimens/Selects.qml`. Deleted the prototype (`data/prototypes/select.md`) and its specimen (`qml/prototypes/SelectShapes.qml`).

What it costs: works naturally inside boxed settings lists, less obvious as a standalone control in a free-form grid; the popup menu surface itself remains an open follow-up if needed.
