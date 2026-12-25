# Research: the checkbox (square multi-select or dialog option, with unchecked, checked and indeterminate states): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `checkbox` entry (and `UiCheckbox`). Nothing here is a rule until the user adopts it. Came from `.scratch/thunar/audit.md` T7 (`checkbox and select`: prototyped one at a time, starting with `checkbox`).

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **QML / `lomo-shell` / `uidb`**: **0 checkboxes** today (on/off settings in lists use `UiSwitch`).
- **Obsidian**: `.checkbox-container` in `obsidian_notch.css:600-621` is actually the `34 × 20` toggle switch; for Markdown task checkboxes, `obsidian.rs:214-216` sets `--checkbox-color: accent`, `--checkbox-color-hover`, `--checkbox-marker-color: on-accent`.
- **Thunar / GTK** (`.scratch/thunar/audit.md` T7): Preferences dialogs use the default `adw-gtk3` checkboxes.

### What the systems say

- **Material 3**: `18 × 18` box, `2px` radius, `2dp` outline when unchecked, solid `primary` fill with checkmark when checked (dash for indeterminate), `48 × 48` touch target.
- **Apple HIG (macOS)**: `~16 × 16`–`18 × 18`, `4px` radius, native checkmark / dash for mixed state.
- **GNOME / libadwaita**: `16 × 16`, `3–4px` radius, soft rounded square.
- **Microsoft Fluent 2**: `16 × 16` (medium) / `20 × 20` (large), `4px` radius (circular variant strictly restricted to task lists so it is never confused with radio buttons).
- **IBM Carbon**: `16 × 16`, sharp `0–2px` radius for data-dense enterprise tables.
- **Accessibility (WCAG 1.4.11 & 2.5.8)**:
  - Unchecked box boundary must reach **3:1 non-text contrast** against its background (a pale borderless fill fails this).
  - Target size must be at least `24 × 24` (carrying the click on the whole `30px` row satisfies this cleanly).
  - State must never depend on colour alone (empty box vs checkmark vs horizontal dash).
  - Keyboard: `Tab` focuses the row/checkbox, `Space` toggles.

### Questions, in the order to prototype (one per prototype)

1. **Visual form (unchecked, checked, indeterminate)**: flat borderless `softDeep` vs `1.5px` `fgMuted` border (WCAG 3:1), and solid `accent` fill vs soft `softAccent` fill when checked.
2. After the look is chosen: whether a checkbox row uses the `UiListRow` current-item accent line or its own hover tone (and confirm `Space` / `Enter` toggle).

### Candidates for prototype 1 (`checkbox`)

Drawn inside a real `softCard` (radius `16`, padding `12`) with three `30px` rows showing all three states: `Show hidden files` (unchecked), `Confirm before delete` (checked), `Auto-select folders` (indeterminate). All boxes use our decided `radius` floor (`4`) or well radius (`8`), and our decided icon sizes (`10` micro / `16` small):

- **A: flat filled (`softDeep` off, solid `accent` on)** — Principle: kit decision 13 (no outlines, flat fills only). `16 × 16`, `radius: 4`, `10px` `check`/`remove` in `accentFg`. Cost: `softDeep` unchecked fill is below WCAG 1.4.11's 3:1 boundary contrast.
- **B: bordered off (`1.5px` `fgMuted`), solid `accent` on** — Principle: Material 3 / Fluent 2 / GNOME / WCAG 1.4.11 (unchecked border is 7.51:1 dark, 5.98:1 light on Ocean `softCard`). `16 × 16`, `radius: 4`, `10px` `check`/`remove` in `accentFg`. Cost: introduces a `1.5px` border (exception to decision 13).
- **C: bordered off (`1.5px` `fgMuted`), soft `softAccent` on** — Principle: echoes our `button` / `tile` / `icon-button` decisions (no solid accent fills on small controls). `16 × 16`, `radius: 4`, `softAccent` fill with `accent` `10px` check/dash. Cost: lower visual punch when scanning a long list of checked items.
- **D: icon-well box (`22 × 22`, `radius: 8`, `16px` glyph)** — Principle: reuses the exact `icon-well` geometry already in `UiListRow` (zero new box sizes). `softDeep` off (empty), `softAccent` on with `16px` `accent` check/dash. Cost: larger than standard `16 × 16` dialog checkboxes; same low unchecked contrast as A.

### Not verified

- Exact border width and unchecked contrast token of the latest `adw-gtk3` theme installed on this machine.
- Crispness of `10px` `check` / `remove` glyphs inside a `16 × 16` box at scale `1.25` on the laptop (hand check, same note as `switch`).

### Sources

- Material Design 3, [Checkbox](https://m3.material.io/components/checkbox/overview)
- Microsoft Fluent 2, [Checkbox](https://fluent2.microsoft.design/components/web/react/core/checkbox/usage)
- IBM Carbon, [Checkbox](https://carbondesignsystem.com/components/checkbox/usage/)
- W3C, [Understanding 1.4.11 Non-text Contrast](https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast)

## Round 2 (2026-12-23): user feedback — flat with soft accent, stronger dark unchecked fill

The user liked **A with `softAccent`** (flat `16 × 16`, `radius: 4`, no border, checked uses soft accent + `accent` glyph), and noted that in **dark mode** the unchecked `softDeep` box is barely visible on `softCard` (because `softDeep` is `bg + 4.8% fg`, darker than `softCard`!).

Using real tokens from `NotchTheme.qml` and measured contrast from `lomo uidb contrast`:
- **A: `softIconWell` off** (`fg` at 12% dark / 7.5% light — lifts above `softCard` in dark, matches `UiListRow` icon well).
- **B: `softTrack` off** (`softCard` mixed 18% `fg` dark / 11% light — `1.66:1` dark, `1.25:1` light).
- **C: `fgMuted` at 45% off** (measured `2.48:1` dark, `1.96:1` light).
- **D: `fgMuted` at 55% off** (measured `3.11:1` dark, `2.34:1` light — crosses 3:1 in dark).

Prototype updated to keep `16 × 16`, `radius: 4`, no border, and checked = `softAccent` + `10px` `accent` check/dash, varying only the unchecked fill.

## Round 3 (2026-12-23): decision, A (`softIconWell` off, `softAccent` on)

The user chose **A**: flat `16 × 16`, `radius: 4`, **no border**, **`softIconWell`** when unchecked (`fg` 12% dark / 7.5% light — reuses `UiListRow`'s icon well tone and lifts above `softCard` in dark mode) and **`softAccent` + `10px` `accent` `check`/`remove`** when checked or indeterminate.

Created `data/entries/controls/checkbox.md` (`adopted`), `qml/ui/UiCheckbox.qml`, and `qml/specimens/Checkboxes.qml`. Deleted the prototype (`data/prototypes/checkbox.md`) and its specimen (`qml/prototypes/CheckboxShapes.qml`).

What it costs: `softIconWell` stays below WCAG 1.4.11's 3:1 boundary contrast (accepted to stay strictly on the flat-fill, borderless kit language); the `10px` glyph inside a `16 × 16` box needs a hand check at scale `1.25` on the laptop alongside the switch glyphs.
