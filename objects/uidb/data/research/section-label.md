# Research: the section label (small heading above a group of rows or rules: `Places`, `Devices`, `FOLLOWS`, `IMPOSES`): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `section-label` entry (and `UiSectionLabel`). Nothing here is a rule until the user adopts it. Came from `.scratch/thunar/audit.md` T1.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- `objects/uikit/qml/NotchSectionLabel.qml`: `9px` bold, uppercase (caller passes uppercase text), `letterSpacing: 1.0`, `fgMuted` (`accent` for the one caption that names the page).
- `objects/uidb/qml/UiDbBlock.qml:28-34` (`component Cap`): the exact same recipe (`9px` bold, uppercase, `letterSpacing: 1.0`, `fgMuted`) for `FOLLOWS`, `IMPOSES`, `KNOWN DRIFT IN THE CODE`, `TOKENS`.
- `objects/thunar/css/thunar.css` & `.scratch/thunar/audit.md` (T1): Thunar's sidebar titles (`Places`, `Devices`, `Network`) are **`14px` bold `fg`** — heavier than the rows beneath them. Note: GTK3 `TreeView` category rows cannot be restyled independently of normal rows with CSS `text-transform` alone (may require accepting GTK's casing or a custom sidebar).

### What the systems say

- **Apple HIG**: small text (`subheadline` / `footnote`, ~11–13pt), traditionally uppercase with medium/semibold weight and secondary/tertiary muted label colour. (SwiftUI defaults to uppercase section headers unless `.textCase(nil)` is passed.)
- **Material 3**: **sentence case** (`Label Medium` / `Title Small`, ~12–14pt), medium weight (500), `On Surface Variant` (muted colour). Avoids forced uppercase.
- **Microsoft Fluent 2**: **sentence case**, ~12pt, semibold (600), `NeutralSecondary` / `NeutralTertiary` (muted).
- **GNOME HIG**: **sentence case**, small/caption size, bold/semibold, dimmed foreground. Explicitly discourages forced uppercase transforms for readability and localization.
- **Accessibility**: section labels should expose heading/grouping semantics (`heading` role / AT-SPI / UIA) rather than receiving keyboard focus, and must maintain readable contrast against the card surface (`fgMuted` is 7.51:1 dark, 5.98:1 light on Ocean `softCard`).

### Questions, in the order to prototype (one per prototype)

1. **Typography and casing of a section label**: keep the kit's `9px` bold uppercase tracked, move to `10px` uppercase (matching our `notice` / detail size), move to `11px` sentence case semibold (Material / Fluent / GNOME), or keep Thunar's `14px` bold `fg`?
2. After the look is chosen: exact spacing above/below the section label (on the `spacing` list: `4`, `6`, `8`, `12`) and whether `accent` is allowed for the page-level caption.

### Candidates for prototype 1 (`section-label`)

Drawn inside a real list card (`softCard`, radius `16`, padding `12`) with two groups of real `UiListRow`s (`Places`: `Home`, `Documents`; `Devices`: `USB Drive`), spacing `6` between the label and its rows, `12` between groups:

- **A: today / kit (`9px` bold uppercase, tracking `1.0`, `fgMuted`)** — Baseline from `NotchSectionLabel.qml` and `UiDbBlock.qml`. Strong recession from the rows. Cost: `9px` is tiny (harder to read at 1.25 scale); forced uppercase hurts long labels and localization.
- **B: sentence case (`11px` semibold, no tracking, `fgMuted`)** — Principle: Material 3 / Fluent 2 / GNOME HIG. Natural reading, matches the row's `11px` scale while receding via `fgMuted`. Cost: closer in size to the rows beneath it (relies on colour and vertical spacing).
- **C: uppercase (`10px` semibold, tracking `0.8`, `fgMuted`)** — Principle: middle ground between our kit and Apple HIG (`10px` matches `UiNotice` and secondary labels). Cost: still uppercase (less readable for long phrases; GTK3 tree-row constraint remains in Thunar).
- **D: Thunar T1 (`14px` bold, sentence case, `fg`)** — Baseline from Thunar's sidebar today. Very prominent. Cost: visually outweighs the rows and competes with the actual items beneath it.

### Not verified

- Whether Thunar's sidebar category rows (`Places`, `Devices`, `Network`) in the exact version installed on this machine expose a separate CSS selector from regular rows (conflicting community reports).
- Readability of `9px` uppercase tracked labels at scale `1.25` on the laptop screen (hand check).

### Sources

- Material Design 3, [Navigation drawer](https://m3.material.io/components/navigation-drawer/overview)
- Microsoft Fluent 2, [Nav](https://fluent2.microsoft.design/components/web/react/core/nav/usage)
- Apple HIG / SwiftUI, [Section textCase](https://developer.apple.com/documentation/swiftui/list)
- Thunar GTK3 CSS, [Xfce Docs](https://docs.xfce.org/xfce/thunar/hidden-settings)

## Round 2 (2026-12-23): decision, B (11px semibold sentence case, `fgMuted`)

The user chose **B**: **`11px` semibold, sentence case, letter-spacing `0`, `fgMuted`** (Material 3 / Fluent 2 / GNOME HIG principle).

Created `data/entries/atoms/section-label.md` (`adopted`), `qml/ui/UiSectionLabel.qml`, and `qml/specimens/SectionLabels.qml`. Replaced `Cap` uses in `UiDbBlock.qml` with `UiSectionLabel` (sentence case: `Follows`, `Imposes`, `Known drift in the code`, `Tokens`). Deleted the prototype (`data/prototypes/section-label.md`) and its specimen (`qml/prototypes/SectionLabelShapes.qml`).

What it costs: the section label is the same pixel size (`11px`) as row titles, so separation relies on colour (`fgMuted`), weight (`DemiBold`), and spacing (`4` below, `12` above); `NotchSectionLabel.qml` (`9px` bold uppercase tracked) changes at migration.
