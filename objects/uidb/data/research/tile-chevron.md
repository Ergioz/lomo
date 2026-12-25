# Research on the hover and resting affordance of a drillable toggle tile's chevron.

## Round 1 (2026-12-24): Separate target affordance on a drillable `UiTile`

### Why this question reopened
The adopted `tile` entry (`objects/uidb/data/entries/controls/tile.md`, 2026-12-23) merged the old `NotchTile` `22×22` hover pill into a single `hot` state on the whole tile, leaving the `30px` chevron `MouseArea` visually indistinguishable from the toggle body. While auditing Control Center (`IslandBatteryControl.qml`), removing the last leftover `22×22` `softDeep` pill from the VPN row made all three tiles (Wi-Fi, Bluetooth, VPN) consistent, but immediately highlighted the UX gap: hovering the chevron gives no cue that clicking it opens a sub-view instead of toggling the radio.

### Census of our own code
- `objects/uikit/qml/ui/UiTile.qml`: `38px` high, `radius: 12`, left icon well `22×22` `radius: 8` at `x: 8`, right chevron `16px` `UiIcon` at `x: width - 8 - 16`. `body` fills the tile; `chevron` is a `30×38` `MouseArea` on the right. Both feed the single `hot` state (`softHover` on off, `mixColors(softAccent, fg, 0.08)` on on).
- `objects/notch/notchbattery/qml/IslandBatteryControl.qml`: Wi-Fi and Bluetooth use `NotchTile` (wraps `UiTile`). VPN is a full-width `38px` `Rectangle` with the same `30px` right chevron target (previously had a `22×22` `radius: 8` `softDeep` hover pill, removed during the 2026-12-24 consistency fix).

### What design systems do
- **GNOME Shell Quick Settings (`QuickMenuToggle`) & Libadwaita (`AdwSplitButton`)**: splits a toggle into two distinct CSS nodes — the main toggle body and a trailing menu/arrow button (`quick-toggle-menu-button` / `menubutton`) separated by a subtle divider line — where each half has its own independent `:hover` and `:active` background state.
- **Windows 11 Quick Settings**: Wi-Fi and Bluetooth tiles are split buttons; hovering separates the toggle half and the chevron half with a subtle vertical divider and independent hover highlight so users don't accidentally toggle the radio when opening the network list.
- **Material 3 Expressive (`Split Button`)**: pairs a primary segment and a trailing chevron segment inside a shared silhouette, using a tighter inner corner radius or `2dp` gap to show two distinct targets.
- **Fluent 2 (`SplitButton`)**: manages shared group hover while keeping primary action and menu trigger distinctly targetable (`>= 24×24px` target size guideline for WCAG 2.2 AA). The divider line adapts to hover tokens and stays visible in forced-colors mode.

### Trade-offs & Notch constraints
- Our `UiTile` is **only `38px` tall**, and two tiles share `392 - 44 = 348px` (each ~`171px` wide) in the notch. Adding permanent vertical dividers or strong always-on button chrome adds visual density to a compact bento block.
- On the other hand, **a silent chevron** (current `tile.md`) hides the split-action affordance completely until the user discovers it by accident.
- Every option preserves `UiTile`'s adopted geometry (`38px` high, `radius: 12`, `22×22` `radius: 8` icon well, `16px` outlined `UiIcon`, `30px` chevron target).
- Reusing `22×22` `radius: 8` for the chevron pill keeps complete geometric symmetry with the left icon well (`22×22`, `radius: 8`, centered vertically, `8px` from the outer edge).

### Not verified
- Exact pixel width and opacity of GNOME Shell's `.quick-toggle-separator` in the installed GNOME theme (not on this Niri system).
- Whether `softDeep` on `softCard` and `softAccentFill` on `softAccent` meet WCAG 3:1 non-text contrast in both dark and light sample themes (needs `lomo uidb contrast` measurement if adopted).
- Hover behavior on touch/high-DPI (`1.25×` laptop scale) where `22×22` is visually `27.5×27.5` device px while the hit area remains `30×38`.

### Questions for the next round
- Should a split-action tile show its chevron target **only on hover** (B/C) or **always at rest** (D)?
- When hovering the **chevron**, should the **whole tile** also show hover tone, or **only** the chevron zone (so the user knows the click will NOT toggle Wi-Fi/Bluetooth/VPN)?
- Once decided, should the VPN row in `IslandBatteryControl.qml` also adopt the exact same `UiTile` component (with a `singleLine` or full-width layout option)?

## Round 2 (2026-12-24): Decision — Option B (`Hover pill 22×22, r8`)

The user chose **B (Hover pill `22×22`, `radius: 8`)** and asked to measure the pill contrast on an **on** tile so it does not blend in.

Measured via `lomo uidb contrast` across all 6 sample palettes (Ocean, Ember, Forest — dark and light):

| Pair | Ocean D | Ocean L | Ember D | Ember L | Forest D | Forest L |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `softAccentFill` on `softAccent` (adopted well & pill on) | 1.36 | 1.16 | 1.37 | 1.16 | 1.41 | 1.15 |
| `fg@0.12` on `softAccent` (alt) | 1.42 | 1.27 | 1.41 | 1.27 | 1.42 | 1.27 |
| `fg@0.14` on `softAccent` (alt) | 1.51 | 1.32 | 1.50 | 1.33 | 1.51 | 1.32 |
| `softDeep` on `softCard` (pill off) | 1.06 | 1.23 | 1.06 | 1.24 | 1.06 | 1.23 |
| `fg` glyph on `softAccentFill` | 8.67 | 12.22 | 8.37 | 12.51 | 8.08 | 12.56 |
| `fg` glyph on `softDeep` | 17.16 | 14.08 | 16.89 | 14.10 | 17.46 | 14.17 |

Decision recorded in `objects/uidb/data/entries/controls/tile.md` and applied to `objects/uikit/qml/ui/UiTile.qml` and the VPN row in `objects/notch/notchbattery/qml/IslandBatteryControl.qml`. Prototype `objects/uidb/data/prototypes/tile-chevron.md` and specimen `objects/uidb/qml/prototypes/TileChevron.qml` deleted.

What the choice costs:
- Initially set to `softAccentFill` (on) and `softDeep` (off), which measured `1.15–1.16:1` in light (on) and `1.06:1` in dark (off) and looked too faint on the live notch.

## Round 3 (2026-12-24): Stronger hover pill tones (`fg@0.18` on, `fg@0.16` off)

After live testing, the user reported the hover pill was too faint on both light and dark. Measured stronger `fg@alpha` / `accent@alpha` fills with `lomo uidb contrast`:

| Pair | Ocean D | Ocean L | Ember D | Ember L | Forest D | Forest L |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `fg@0.12` on `softCard` (off) | 1.36 | 1.28 | 1.36 | 1.28 | 1.37 | 1.28 |
| `fg@0.16` on `softCard` (off, adopted) | 1.55 | 1.39 | 1.54 | 1.40 | 1.56 | 1.40 |
| `fg@0.20` on `softCard` (off) | 1.77 | 1.52 | 1.76 | 1.53 | 1.79 | 1.53 |
| `fg@0.18` on `softAccent` (on, adopted) | 1.70 | 1.44 | 1.69 | 1.44 | 1.70 | 1.44 |
| `fg@0.22` on `softAccent` (on) | 1.92 | 1.57 | 1.91 | 1.58 | 1.92 | 1.58 |
| `accent@0.35` on `softAccent` (on) | 2.16 | 1.60 | 2.21 | 1.58 | 2.33 | 1.56 |

Updated `UiTile.qml`, `IslandBatteryControl.qml`, and `tile.md` to `fg@0.18` (on) and `fg@0.16` (off).

## Sources
- GNOME JavaScript Guide — Quick Settings (`QuickMenuToggle`): https://gjs.guide/extensions/topics/quick-settings.html
- Libadwaita `AdwSplitButton`: https://gnome.pages.gitlab.gnome.org/libadwaita/doc/1-latest/class.SplitButton.html
- Microsoft Fluent 2 `SplitButton`: https://fluent2.microsoft.design/components/web/react/core/splitbutton/usage
- Material 3 Expressive Split Button: https://m3.material.io/components/split-button/overview
