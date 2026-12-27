# Research: the dialog window (Preferences, Bulk rename, Delete confirmation, modal prompts): what our code does, what the systems say, and the question to prototype (living document, one section per round).

Feeds a future `dialog` entry (and `UiDialog` / the dialog root in `radius.md`). Nothing here is a rule until the user adopts it. Came from `.scratch/thunar/audit.md` T7 and T8.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- **Thunar T7 (Preferences)** (`.scratch/thunar/audit.md`): content abuts the window edge (no L0 padding), groups are not inside blocks, checkboxes and selects are stock `adw-gtk3` shapes.
- **Thunar T8 (Bulk rename)**: no L0 padding (action buttons touch the right and bottom edges), the list has no block, the help button uses the stock blue `suggested` style.
- **QML / `uidb`**: **0 dialog components** today.
- **Existing radius roots** (`data/entries/foundations/radius.md`):
  - **Window**: block `16`, padding `8`, card `8`, padding `4`, control `4`.
  - **Notch panel**: island `24`, margin `12`, card `12`, padding `6`, control `6`.
  - `radius.md` explicitly leaves a dialog as a future root: *"A new root (a menu, a dialog, a popover) picks its own radius and padding and derives the rest."*

### What the systems say

- **Material 3 (`Basic Dialog`)**: `28dp` container radius, `24dp` internal padding on all sides, width `280–560dp`; action buttons aligned to the trailing edge (secondary left, primary far right).
- **GNOME / libadwaita (`AdwDialog`, `AdwAlertDialog`)**: vertical stack (heading, body, optional extra child, response buttons); HIG spacing constants in increments of `12px`/`24px`; semantic button appearances (`default`, `suggested`, `destructive`).
- **Microsoft Fluent 2 (`Dialog`)**: `8–12px` surface radius, `16–24px` internal padding (plus extra `24px` bottom padding when there is no footer), right-aligned `DialogActions` (max 3 buttons, Cancel left of Primary).
- **Apple HIG (macOS `Alerts` / `Sheets`)**: `10–12pt` window corner radius, `16–20pt` edge margins, `8pt` inter-button spacing, trailing-aligned actions (default/primary far right).

### Questions, in the order to prototype (one per prototype)

1. **Dialog root geometry (outer radius, body padding, block gap)**: reuse the Window root (`r16`, `pad 8`, inner card `r8`, gap `6`), use a roomier inset (`r16`, `pad 12`, inner card `r4`, gap `8`), reuse the Notch root (`r24`, `pad 12`, inner card `r12`, gap `6`), or today's Thunar T7/T8 baseline (`pad 0`, no card block, buttons touching edges)?
2. After the geometry is chosen: footer button alignment (trailing vs full-width split), optional titlebar/header close button, and whether a confirmation dialog uses `UiInfoBar`/icon header or plain heading + body text.

### Candidates for prototype 1 (`dialog`)

Drawn as a small confirmation / settings dialog (`292px` wide) containing a bold title (`"Delete 3 files?"`), a quiet `softCard` block with short body copy (`"Items will be moved to Trash."`), and a trailing footer with two decided `UiButton`s (`"Cancel"` + `"Delete"` `danger: true`, `dense: true`, `6px` gap):

- **A: Window root (`r16`, `pad 8`, card `r8`, gap `6`)** — Principle: zero new roots — a dialog in Niri *is* a window and reuses the exact concentric chain from `radius.md` (`16 - 8 = 8`, `8 - 4 = 4`). Cost: tighter outer margin (`8px`) than M3/Fluent (`24px`).
- **B: Roomy inset (`r16`, `pad 12`, card `r4`, gap `8`)** — Principle: borrows more breathing room from Fluent/GNOME (`12px` edge padding, `8px` spacing) while keeping the `r16` window corner. Cost: `16 - 12 = 4` collapses the inner card to the `4px` floor, leaving no concentric step between card and controls.
- **C: Notch root (`r24`, `pad 12`, card `r12`, gap `6`)** — Principle: closer to Material 3's softer floating dialog (`24px` vs `28dp`) while keeping an exact concentric chain (`24 - 12 = 12`, `12 - 6 = 6`). Cost: introduces a rounder silhouette than every other window in Niri.
- **D: today (Thunar T7/T8 baseline: `pad 0`, no card)** — Content and footer buttons abut the dialog edges with zero outer inset and no `softCard` container. Breaks `radius` and `spacing` rules.

### Not verified

- Exact GTK3 dialog padding override behavior in Thunar's Preferences and Bulk rename dialogs (`.scratch/thunar/audit.md` T7/T8).
- Whether Niri's rounded window clip (`12px` in compositor) interacts with a `24px` dialog corner in candidate C.

### Sources

- Material Design 3, [Dialogs — Specs](https://m3.material.io/components/dialogs/specs)
- GNOME libadwaita, [AdwDialog](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.Dialog.html)
- GNOME libadwaita, [AdwAlertDialog](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.AlertDialog.html)
- Microsoft Fluent 2, [Dialog](https://fluent2.microsoft.design/components/web/react/core/dialog/usage)
- Apple Human Interface Guidelines, [Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts)

## Round 2 (2026-12-23): decision, A (Window root: `r16`, `pad 8`, card `r8`, gap `6`)

The user chose **A**: a dialog reuses the exact **Window** concentric chain from `radius.md` (`16` outer, `8` padding, `8` inner `softCard` block, `6` vertical gap between title, card and footer, trailing dense `UiButton` actions). Zero new roots introduced.

Created `data/entries/containers/dialog.md` (`adopted`), `qml/ui/UiDialog.qml`, and `qml/specimens/Dialogs.qml`. Deleted the prototype (`data/prototypes/dialog.md`) and its specimen (`qml/prototypes/DialogShapes.qml`). Removed `dialog window` from `data/backlog.md`.

What it costs: tighter `8px` outer margin than Material 3 / Fluent (`24px`), accepted for strict consistency with Niri windows.

## Round 3 (2026-12-27): dialogs in LibreWolf, the dialog entry or the popover card

The dialogs stay Firefox's own (subdialog documents): text, fields and buttons are upstream. `Ctrl+D` and the star did not work with the restyle: Firefox found no visible icon to anchor its panel to.

No web round: the content is Firefox's and the question is only its shape.

Candidates, captured on a confirmation and on Add Bookmark, in dark and light:
- A, the entry `dialog`: radius 16, padding 8, an inner card, buttons 26.
- B, the card of the menus and the prompts: radius 12, padding 6, no inner card, buttons 30.

Not verified:
- Other dialogs (clear history, open with, quit), the settings' subdialogs, keyboard travel over the buttons.

Decision (2026-12-27): B. The star's panel takes the same card and hangs from the address bar, like a permission prompt.
