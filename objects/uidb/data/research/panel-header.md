# Research: the notch panel header (`NotchPanelHeader`): what our code has, what `size-scale` already decided, and the comparison prototype (living document, one section per round).

Feeds the decision on whether `NotchPanelHeader` becomes a dedicated `uidb` entry/component (`UiPanelHeader`) or is migrated directly from `size-scale`, `icon-button` and `tab`. Nothing here is adopted until the user decides.

## Round 1 (2026-12-23): census, rules already decided, comparison prototype

### What our code has (`objects/uikit/qml/NotchPanelHeader.qml`)

- Height: `36` (off the size scale).
- Back and minimize/close buttons: `30×30`, `radius: 10`, `1px` `softBorder` outline, `scale: 0.92` on press.
- Tab icon buttons: `30×30`, `radius: 10`, `softAccent` fill when active, `10×2` horizontal gradient dash (`accent` → `secondary`) at the bottom.
- Title block: `14px` bold `fg` over `10px` medium `fgMuted`, `spacing: 1` (off the spacing list).
- Spacing between right-side buttons and tabs: `6`.

### What is already decided

- `size-scale.md` (2026-12-22): panel header is **42 high**, its **26** items (icon tabs, minimize, back) centred with **8** above and below — matching a window's tab strip; title block (`14` bold, `10` subtitle) centred in it.
- `radius.md`: controls in a notch panel have radius **6**.
- `icon-button.md`: `UiIconButton` (`26×26` dense, radius `6`, flat `softDeep` fill, no border, `16px` outlined glyph, `0.98` pressed scale).
- `tab.md` & `interaction-states.md`: flat `accent` indicator line, no gradients (kit decision 13 removed gradients and outlines).

### What the systems say

- **GNOME / libadwaita (`AdwHeaderBar` / `AdwNavigationView`)**: compact popover/window headers combine a leading back button when drilled in, centered/leading title + optional subtitle, and trailing icon actions. Note: `AdwHeaderBar` reserves subtitle height even when empty unless `has-subtitle` is managed.
- **Material 3**: top app bars / popover headers place navigation icon left, title/subtitle middle, actions right, keeping fixed vertical rhythm.
- **macOS Control Center**: lightweight compact headers with trailing controls/tabs and clean flat iconography.

### Candidates (both top-level with icon tabs + close, and drill-down with back button)

- **A: aligned (`42` high, `26` items, `UiIconButton` + flat `accent` tab line)** — follows every adopted rule (`size-scale`, `radius`, `icon-button`, `tab`, no border, no gradient). Cost: +6px taller than today's `36px` header in every notch panel.
- **B: today (`NotchPanelHeader`, `36` high, `30` items)** — baseline. Breaks `size-scale` (`36`), `radius` (`10`), `spacing` (`1`), and kit decision 13 (`1px` border on back/close, gradient dash on active tab).

### Not verified in round 1

- Exact pixel heights of macOS Control Center popover headers across macOS versions.
- Whether `UiPanelHeader` should live as its own `uidb` container entry/component or simply reuse `UiIconButton` + `UiTabStrip` during migration.

### Sources

- GNOME libadwaita, [AdwHeaderBar](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.HeaderBar.html)
- Stack Overflow, [GTK4/libadwaita HeaderBar subtitle space](https://stackoverflow.com/questions/71186787/)

## Round 2 (2026-12-23): decision, A

The user chose **A**: `42` high, `26` items, `UiIconButton` for back/minimize (no border), flat `2px` `accent` line under active icon tab (no gradient). Written as entry `containers/panel-header.md`, real component `objects/uidb/qml/ui/UiPanelHeader.qml`, and specimen `objects/uidb/qml/specimens/PanelHeaders.qml`. The prototype (`data/prototypes/panel-header.md`) and its specimen (`qml/prototypes/PanelHeaderSpec.qml`) were deleted. What it costs: every notch panel header grows by `6px` vertically at migration.
