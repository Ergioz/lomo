# Research: the text field (single-line input for search, quick add, event title, passwords): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `text-field` entry (and `UiTextField`). Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **Shared component** (`objects/uikit/qml/NotchTextField.qml`): `implicitHeight: 38` (already on `size-scale` large), `radius: 10` (breaks the concentric rule: should be `6` inside a notch `r12`/`pad 6` card or `4` inside a window `r8`/`pad 4` card), `color: theme.softDeep`, **`border.width: input.activeFocus ? 1.5 : 1`**, `border.color: input.activeFocus ? theme.accent : theme.softBorder`. Leading glyph `NotchGlyph` at `14px` (now `16px` per `icon-size`), `x: 12`, gap `8` to text, `12px` text (`NotchMetrics.fontField`), muted placeholder at `0.7` opacity.
- **Doc drift** (`docs/notch-ui-kit.md:93`): says "`softDeep` well `radius: 10`, **no outline at rest**, `1.5px accent` on focus" — the code actually draws a `1px softBorder` even at rest.
- **Usages**: 6 `NotchTextField` call sites in `objects/notch/notchclock/qml/` (`IslandClockWellbeing`, `IslandClockFocusRules`, `IslandClockEvent`, `IslandClockCalendar`, `IslandClockPlaces`, `IslandClockLauncher`), plus **15+ raw `TextInput`s** across `Lockscreen.qml`, `IslandThemeStudio.qml`, `NotchMonitorNetwork.qml`, `NotchMonitorDisk.qml`, `NotchControlVpn.qml`, `NotchControlWifi.qml`, `NotchMonitorProcesses.qml`, and `NotchMonitorServices.qml`.

### What the systems say

- **Material 3 (`TextField`)**: separates **Filled** (solid `surface-container` fill with a bottom active indicator line that thickens to `2dp` `primary` on focus) and **Outlined** (transparent with `1dp` `outline` thickening to `2dp` `primary` on focus). Standard height `56dp` (touch-first).
- **GNOME / libadwaita (`GtkEntry`, `AdwEntryRow`)**: `min-height` around `34–40px`, `border-radius: 6–8px`, flat surface with subtle border or shadow; focus uses a `2px` accent `outline` (`-gtk-outline-radius`).
- **Microsoft Fluent 2 (`Input`)**: default `4px` radius (`2px` below `32px`), three appearances: **Outline** (`1px` neutral border, stronger focus border), **Filled** (`filled-lighter` / `filled-darker` surface blended against its container), and **Underline** (bottom stroke only, emphasized on focus).
- **Apple HIG (`TextField`, macOS)**: rounded-rectangle bezel clearly separating the editable target from the canvas; system-drawn translucent accent focus ring on keyboard focus.

### Questions, in the order to prototype (one per prototype)

1. **Container look at rest and focus cue**: borderless `softDeep` well with a `2px` bottom accent line (Material 3 filled / our line language), borderless `softDeep` well with a `1px` accent outline on focus (no border at rest, no jump in width), borderless `softDeep` well with a `2px` left accent line (echoing `list-row` / `select`), or today's `NotchTextField` (`1px softBorder` at rest, `1.5px accent` on focus, `r10`)?
2. After the look is chosen: optional trailing clear (`×`) / password toggle `UiIconButton`, hover cue (if any) when unfocused, and error state (`danger` line/border + supporting message).

### Candidates for prototype 1 (`text-field`)

Drawn inside a small notch card (`softCard`, `r12`, `pad 6`, `spacing 6`) with a `UiSectionLabel` (`"Quick search"`), one field **at rest** (empty with placeholder `"Search apps…"`), one field **focused** (with text `"Fire"` and caret), and one `UiListRow` (`"Firefox"`) directly below. All candidates except `D: today` use height `38` (`size-scale`), radius `6` (concentric inside notch `r12`/`pad 6`), and `UiIcon` `16px` (`icon-size`).

- **A: `softDeep` well + `2px` bottom accent line on focus** — Principle: Material 3 filled text field meets our flat borderless kit and `tab` line language (quiet at rest, unmistakable focus cue without framing the whole box). Cost: bottom line sits close to the rounded corners unless inset horizontally (`x: 8`).
- **B: `softDeep` well + `1px` accent outline on focus** — Principle: `docs/notch-ui-kit.md:93` literally ("no outline at rest"), simplified to a crisp `1px` border on focus so it stays light on logical pixels. Cost: a full outline feels slightly heavier than the line-only cue used on `tab` and `list-row`; also check 1px visibility on light themes.
- **C: `softDeep` well + `2px` left accent line on focus** — Principle: our own `list-row` and `select` focus language (2px round-ended accent line on the left edge, `14px` or `18px` high). Cost: unconventional for a text input, could visually blend with a focused row right below it.
- **D: today (`NotchTextField`: `1px softBorder` at rest, `1.5px accent` on focus, `r10`)** — Baseline from `objects/uikit/qml/NotchTextField.qml`. Breaks two decided rules: `radius: 10` (instead of `6`) and uses a `1px` outline even at rest.

### Not verified

- Contrast of `softDeep` against `softCard` in light sample themes (a borderless `softDeep` well relies on surface separation to read as an editable field).
- Exact `GtkEntry` / `AdwEntryRow` pixel height in current upstream libadwaita default theme (one snippet cited `36–40px`, another CSS example used `38px`).
- Whether `1px` vs `1.5px` vs `2px` outline renders cleanly at scale `1.25` on the laptop.

### Sources

- Material Design 3, [Text fields — Overview](https://m3.material.io/components/text-fields/overview)
- Material Design 3, [Text fields — Specs](https://m3.material.io/components/text-fields/specs)
- Microsoft Fluent 2, [Input](https://react.fluentui.dev/?path=/docs/components-input--docs)
- GTK 4, [CSS Properties](https://docs.gtk.org/gtk4/css-properties.html)
- Apple Human Interface Guidelines, [Text fields](https://developer.apple.com/design/human-interface-guidelines/text-fields)

## Round 2 (2026-12-23): decision, A (borderless `softDeep` well, `2px` bottom accent line on focus)

The user chose **A**: a borderless **`softDeep`** well (`38` high, concentric `radius: 6` inside notch cards / `4` inside windows, leading `16px` `UiIcon`) with a **`2px` round-ended `accent` line** inset `6px` along the bottom edge while focused (and the leading icon turning `accent`).

Created `data/entries/controls/text-field.md` (`adopted`), `qml/ui/UiTextField.qml`, and `qml/specimens/TextFields.qml`. Deleted the prototype (`data/prototypes/text-field.md`) and its specimen (`qml/prototypes/TextFieldShapes.qml`).

What it costs: relies on `softDeep` vs `softCard` contrast to read as an input when unfocused, and the bottom line sits close to the rounded lower corners (mitigated by the `6px` horizontal inset). Not yet decided: trailing clear / password toggle `UiIconButton`, hover cue when unfocused, and error state.
