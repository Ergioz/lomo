# Notch UI Kit

The catalogue of widgets used inside `lomo-shell` notch panels (`Island*Panel.qml`, `Notch*.qml`): what each one is called, when to use it, how it is built, and how it behaves. New panels pick widgets from here instead of inventing markup. If a panel needs something the kit does not have, add it to the kit first (see [Adding or changing a widget](#adding-or-changing-a-widget)).

The live version of this catalogue is `objects/UiKitGallery.qml`: a standalone Quickshell window with three pages, each loaded only while shown. **Panels** (`UiKitPanels.qml`) is a preview of the screen, at the real output's logical size: a sample gradient wallpaper, the screen frame (`ScreenFrameArt.qml`) and the real Island on a mock daemon (`UiKitDaemon.qml`). The theme and polarity are picked in the Theme panel inside the preview, not in the top bar. Everything is sample data (`RuntimeMode.preview` keeps the panels from reading or changing audio, Bluetooth, Wi-Fi or idle state), and the three sample themes (Ocean, Ember, Forest) are fixed colour sets in `UiKitState.qml`, so nothing is read from disk. Open the notch, switch panels and tabs, and jump to any sub-view or state from the side menu (Group › Section › Item, collapsible with the menu button); **Components** (`UiKitComponents.qml`) shows the shared widgets by category (Foundations, Controls, Data and media) in a centred column, one titled block each on the notch surface, with the same collapsible side menu; **Open issues** (`UiKitProposals.qml`) holds proposals with the real components, empty when nothing is pending. The page itself (window, top bar, lists, captions) follows the system theme, the Active Theme file the desktop uses; the Components and Open issues samples take the sample theme (right) and the Dark/Light polarity (left) chosen in the top bar, the page choice sits in the middle. Run `quickshell -p ~/lomo/objects/UiKitGallery.qml` (`LOMO_GALLERY_VIEW=panels|components|issues`, `LOMO_GALLERY_POLARITY=light`, `LOMO_GALLERY_PALETTE=ocean|ember|forest`, `LOMO_GALLERY_CATEGORY=foundations|controls|data`, `LOMO_GALLERY_JUMP="Clock › Focus › Rules"`). Local widgets (the Power hold-to-confirm tile) are covered by the Panels view. To capture a tall panel with `lomo-snap`, set `LOMO_SNAP_H` / `LOMO_SNAP_W` (default crop 440×450).

Colors always come from `NotchTheme` tokens (`theme.*`). The only literal colors allowed are `Qt.rgba(...)` overlays that sit on photographs (hero scrim, on-image text), because those must stay readable in both polarities.

Status per widget: **shared** = lives in a `Notch*.qml` file, **local** = lives inside one panel (extract it when a second panel needs it), **pattern** = no component, copy the spec exactly.

## Panel frame

| Item | Spec |
| --- | --- |
| Width | `preferredWidth: 392` (inner 348: Island adds 22px side margins) |
| Height | `preferredHeight = 66 (Island chrome) + 52 (header 42 + gap 10; gap 8 in Media and Theme) + body + 8 + footer`, computed from data (counts, constants), never from a child's `implicitHeight` |
| Vertical rhythm | 10 header → body, 8 between cards, 6 between tiles of one group |
| Tabs | 2 to 3 tabs in the header; `Tab`/`Shift+Tab`/`1…4` handled by `Island.qml` through `cycleTab`/`selectTab` |
| Transitions | content lives in `NotchViewPane` (fade + slide + 0.985 scale); `slideDirection` follows tab order |
| Keyboard entry points | `handleKeyPressed(event)`, `handleEscape()`, `onClosed()`, `inSubView` |

## Containers

### Card (`softCard`)
The default surface for any group of controls or a list. **pattern**.
- `radius: 14`, flat `theme.cardFill` (`softHover`), no outline.
- Inner padding 12 (10 vertical for slider cards), spacing 6 between rows.
- Keyboard focus on the whole card: border becomes `1.5px theme.accent` (no scale, no dim of the others).
- Hover: not hoverable by itself; only interactive children react.

### Tile
A card that is itself a button (Wi-Fi, Bluetooth). **shared** (`NotchTile`).
- 64px high, `radius: 14`, two per row with 6px gap, or one full width (44px).
- Rest `softCard`, no outline; hover `softHover`; active `softAccent` with no border; unavailable `opacity: 0.45`.
- Pressed: `scale 0.98`. Focus: `1.5px accent` border.
- Icon badge 26×26, `radius: 8`, `softIconWell` at rest, filled `accent` with `accentFg` glyph when active.
- Optional drill-down chevron: 30×30 hit area in the top-right, 14px glyph.

### Attached block (hero + card)
A hero image fused with a card below it. **pattern** (Media).
- Hero 124px high, only the outer corners rounded (art taller than a clipping `Item` so the bottom edge is flat), card hangs below with no top border.
- Text on the image is `Qt.rgba(1,1,1,…)` over a bottom scrim (`0 → 0.78` black), never theme colors.
- Idle (no content): the hero stands alone, fully rounded.

### Empty state
Centered glyph + one sentence + (optional) one action. Reuse the hero (Media) or a card; never a bare paragraph.

## Layout rules

These apply to every panel and are what makes new additions look native.

1. **Nested containers, one level per step.** A panel page is built from containers of increasing depth: **L0** the notch body (the page), **L1** cards (`theme.cardFill` = `softHover`, `radius: 14`, one block per purpose), **L2** groups inside a card (`theme.groupFill` = `softDeep`, `radius: 10`, related controls), **L3** the controls themselves (`softHover` at rest inside a group, `softAccent` when selected). Fills are flat: a level is told apart by its tone alone, never by a gradient or a 1px outline (together they read as glass, see decision 13). Existing `gradient: theme.cardGradient` / `groupGradient` sites keep working: those are flat `Gradient`s with equal stops. Do not skip levels and do not put loose controls directly on L0.
2. **Groups live in a block.** Any set of two or more related controls (variant + scheme grid + seed + contrast; the three sliders; Paper filter toggle + style + strength) sits inside one L1 card. A single self-contained bar (a segmented control, an icon bar) may stand alone between blocks.
3. **Blocks adapt to their content.** A card is exactly as tall as its rows (capped, then it scrolls) and the panel height follows from data (`preferredHeight`); never leave a fixed-height block with empty space under few items (System Tray, lists).
4. **Icon actions are quiet.** Actions that have a clear icon use `NotchIconButton` (no fill, tinted glyph, soft hover); the relevant action of a block (save, add, quick connect) uses `emphasis` (light accent gradient). Labelled `NotchButton`s are for the rare action that needs a word.
5. **Buttons hug their content.** A labelled button is as wide as its icon, label and padding, never stretched; the container places it left, right or centered.
6. **Controls inside a card use the deeper fill.** On a card surface, chips, tracks and wells use `softDeep` at rest, `softHover` on hover, `softAccent` when selected.
7. **One corner-radius scale**: **14** for cards, tiles and hero blocks; **10** for buttons, rows, tabs, chips and segmented tracks; **8** for icon wells, inner segments and small buttons. Circles and micro shapes (tracks 3, keycaps 5/6, dashes) are exempt. So is the window box (see "Window box"): its radii are geometry shared with the screen frame (window 12, ring and band 16), not widget radii.
8. **Icon wells are 26×26 radius 8**; a 30×30 radius 10 well is allowed for large rows only.
9. **One filled-accent button per view**, always the primary action. A button on an image uses dark glass (`Qt.rgba(0,0,0,.58)` + 1px white 16%) and fills with accent only on keyboard focus.
10. **One indicator per row.** A list row shows a value once: a heat band behind the row *or* a bar under it, never both.

## Buttons

| Widget | Use it for | Spec | Status |
| --- | --- | --- | --- |
| **NotchIconButton** | Any action with a clear icon (image, folder, restart, stop, play) | 32 (or 24/26 in dense rows), `radius: 10` (8 below 30px), no fill at rest, glyph tinted by `tone` (`muted`, `accent`, `fg`, `danger`, `success`), hover `softHover` (`softDanger`/`softSuccess` for those tones), `toggled` softAccent, `focused` 1.5px accent, `available: false` 0.38. `emphasis`: light horizontal gradient `accent .26 → secondary .14` for the relevant action of a block | shared (`NotchIconButton`) |
| **NotchIconBar** | A set of related icon actions as one unit (media transport) | One `softDeep` track (38 high, `radius: 10`), 44×32 segments `radius: 8`; the highlighted segment is soft-accent with an accent glyph (play/pause); toggled segments get an accent glyph; unavailable 0.38; focus 1.5px accent on the segment | shared (`NotchIconBar`) |
| **NotchButton** | The rare action that needs a word | 32 high, `radius: 10`, content width + 28. `neutral`, `soft`, `primary` (see Layout rule 9) | shared (`NotchButton`) |
| **Header tab button** | Switching a panel tab | 30×30, `radius: 10`, active `softAccent` + accent glyph (15px) lifted 1px + 10×2 gradient dash at `bottom: 3`, hover `softHover`, pressed `0.92` | shared (`NotchPanelHeader`) |
| **Minimize / back button** | Collapsing the notch, leaving a sub-view | 30×30, `radius: 10`, `softCard`, hover `softHover`, 16px chevron | shared (`NotchPanelHeader`) |
| **Icon well button** | Mute toggle on a slider, small icon with a state | 26×26, `radius: 8`, `softDeep`; muted `softDanger` + `danger` glyph; highlighted `softAccent` | shared (`NotchSlimSlider`) |
| **Hold-to-confirm tile** | Destructive or irreversible actions (Reboot, Shutdown) | 60 high, `radius: 14`, 750ms sweep fill (`softDangerFill`), border `danger` on focus; non-destructive instant actions use the same tile with `softAccentFill` | local (Power tab) |
| **NotchPill** | Filter chips and compact text actions in sub-views | 24 high (22 compact), `radius: 8`, content width + 12, rest `softCard` (`softDeep` in a card), hover `softHover`, `active` soft-accent, `danger`, `success`, `focused` 1.5px accent, disabled 0.45 | shared (`NotchPill`) |

## Controls

| Widget | Use it for | Spec | Status |
| --- | --- | --- | --- |
| **Slim slider** | Any 0–100 value that is edited in place (volume, mic, brightness, strength) | 28 high: 26×26 icon well, 10px `fgMuted` label + optional accent detail link with chevron, 10px tabular percent, 6px track (`softTrack`) with accent→secondary gradient fill, 12px `knob` thumb (hit area 18px, 4px below the slider). Keyboard: `←/→` ±5%, left 3px accent bar when highlighted. Always inside a **slider card** | shared (`NotchSlimSlider`) |
| **Slider card** | Hosting 1–3 slim sliders | Card, margins 12/10, spacing 6; 1 slider = 48 high | pattern |
| **Scrubber** | Position in a track (media) | 18px hit area, 4px track (6px on hover/focus/drag, `softTrack`), gradient fill, 10px `knob` thumb on hover/focus, 10px tabular timestamps (40px wide) on both sides; keyboard focus adds a `1.5px accent` ring (`radius: 10`, 4px outside) | shared (`NotchScrubber`) |
| **Toggle switch** | On/off setting | 34×20, `radius: 10`, `softTrack` → `accent`, 16px `knob` | shared (`NotchToggleSwitch`) |
| **Segmented control** | 2–4 mutually exclusive modes of one setting | 32 high (28 in dense cards), `softDeep` track, 8px segments, active `softAccent` + accent label (11px bold), optional 12px icons, hover `softHover`, focus `1.5px accent` on the segment | shared (`NotchSegmentedControl`) |
| **Ring gauge** | A live 0–100 metric (CPU, GPU), or with `plain` a countdown (Focus) | 52 diameter, 5px stroke (Focus: 64, 6px). `plain` drops the percent and the red above 85%: it shows `label` and is `tint`-coloured (accent for focus, secondary for breaks) | shared (`NotchRingGauge`) |
| **Band chart** | One series against a baseline (screen time per hour or day, focus per day) | Bars of `chartHeight` (56 / 64 / 40) with 3–8px gaps. Shared part `softAccent`, excess a solid band of `moreColor`, shortfall a 45% `lessColor` fill; the owner picks the colours: screen time `warning` for more and `success` for less, focus the opposite. Optional accent underlines (`focusBands`), outlined `selected` slot, 9px labels, legend row (`showLegend`); `compare: false` draws plain bars; reports `slotClicked` | shared (`NotchBandChart`) |
| **List row** | An icon well, a title and detail, and a trailing control (Wellbeing: sub-view rows with a chevron, Focus rules with a switch and a value pill, session history with a duration) | Well 26 (22 in dense lists) `radius: 8` `softIconWell`, 11px `fg` title, 9px `fgMuted` detail, trailing slot (children go there) with 8px spacing; `clickable` adds a `softHover` hover and `focused` the 1.5px accent ring; owner sets the height (34 to 42) | shared (`NotchListRow`) |
| **Section label** | A caption over a group of rows or cards | 9px bold, 1.0 letter spacing, `fgMuted`, uppercase text written by the owner | shared (`NotchSectionLabel`) |
| **Card** | Any L1 container in a panel | `radius: 14`, flat `cardFill`, no outline; the owner sets the height | shared (`NotchCard`) |

| **Scrub chart** | One series over time that the user can scrub (weather 24h) | Filled curve (accent, 2px stroke, 14% fill) over `plotHeight` (40 compact, 92 large), 1px cursor line + 10px dot, 9px `fgMuted` axis labels centred under their index. Hover or drag moves the cursor and emits `indexMoved`; the owner derives readouts and tiles from `index`, so the page follows. Keys (owner): `←/→` ±1h, `⇧+←/→` ±6h, `Home` = now | shared (`NotchScrubChart`) |
| **Month grid** | A month of days with markers (Today) | Title + month arrows (24px icon buttons), 9px weekday letters, 5 or 6 rows of 26px; day chip 30 wide `radius: 8`: today `accent` fill, selected `softAccent` + accent number, keyboard focus `1.5px accent`; up to 3 3px marker dots, Sundays and holidays in `warning`, optional quiet ISO week gutter (20px). It reports `daySelected` and `monthStep`; the owner owns the selection | shared (`NotchMonthGrid`) |
| **Text field** | One-line input: quick add, event title, city search | `softDeep` well `radius: 10`, no outline at rest, `1.5px accent` on focus, optional leading icon (14px, accent on focus), 12px text (13 for titles), muted placeholder at 0.7 opacity. Escape always goes to the owner through `escaped` (clear, then go back or release focus). Every key press reaches the owner first through `keyPressed` (set `event.accepted` to take it); the field also offers `insertText` / `backspace` for keys that arrived elsewhere | shared (`NotchTextField`) |

## Rows and lists

| Widget | Use it for | Spec | Status |
| --- | --- | --- | --- |
| **Drill-down row** | Opening a sub-view or another tab | Card or tile content + **14px `chevron_right`**, `opacity 0.55` at rest, `1.0` + `theme.fg` on hover or keyboard focus. Stacking: row `MouseArea` first, inline buttons after | pattern |
| **App card / row** | An app with its cover in the Launcher tab | Grid card 126 high, `radius: 14`: cover 48 (`radius: 14`), name 12 bold, window count 9 muted, the two `NotchIconButton`s under the text on hover or focus. List row 60 high like a Power pill: cover 38 (`radius: 10`), name 13 bold and status 9 muted, the two buttons stacked on the right. App covers are app art, so they are exempt from the 26/30 icon-well sizes; the grid card and list row keep the Power pill's `radius: 14` by design. Selected = `softAccent` + 1.5px accent outline; a green dot on the cover marks a running app | local (`IslandClockLauncher.qml`) |
| **Window card** | One open window of the selected app | 46 high, `radius: 10` `softDeep`, 30×30 glyph well (`radius: 10`), title 11 and workspace 9 muted; the focused window is marked. Sits in a `NotchCard` titled by a `NotchSectionLabel` | local (`IslandClockLauncher.qml`) |
| **Picker list** | Choosing one item from a set (audio sinks, MPRIS players) | Card, rows 34 high on a 38 pitch (4 spacing), padding 6, row `radius: 10`; selected row `softAccent` + `check` glyph; hover `softHover`; focus `1.5px accent`; empty text 11px `fgMuted`; optional 9px bold uppercase section title above | shared (`NotchControlAudioList`) |
| **Section label** | Naming a group when a card has no heading | 9px bold, `letterSpacing: 1.0`, uppercase, `fgMuted`, 2px left inset | pattern |

## Chrome

| Widget | Spec | Status |
| --- | --- | --- |
| **Header** | 42 high; title 14 bold `fg`, subtitle 10 medium `fgMuted` (dynamic: state, not a label); tabs + minimize on the right; back button replaces the tabs in a sub-view | shared (`NotchPanelHeader`) |
| **Hint footer** | One per panel at the bottom; collapsed 22px (`?` keycap + "Shortcuts"), expanded adds 16px per row; 1–2 rows of 4 `{key, label}` entries | shared (`NotchHintFooter`) |
| **Keycap** | 16/18 high, `radius: 5/6`, `softDeep` fill; variants `onAccent`, `onDark` | shared (`NotchKeycap`) |
| **Tooltip** | One line: label (`fontBody`) + a compact `NotchKeycap` per key. The notch surface (`theme.bg`), `radius: 8`, 22 high, 8px side padding, no outline, no shadow. Hover tips on notch controls and strips use it; the owner positions it and sets `shown`. Apps' own tooltips (Obsidian `.tooltip`) are written to the same spec (`--lomo-bg` fill, radius 8, body text, no arrow) in `obsidian_notch.css` | shared (`NotchTooltip`) |
| **Waveform** | 4-bar gradient, non-compact in panels, compact in the idle slot; on images it sits in a 28px pill | shared (`NotchWaveform`) |
| **Cover / wallpaper image** | Always `NotchMediaArt` (radius-masked; the mask texture renders at 2× physical size so small chips keep symmetric corners). The Media panel's Players list starts with an "Automatic" row (unpins) before each MPRIS player | shared (`NotchMediaArt`) |
| **Glyphs** | Always `NotchGlyph`; add new vector paths there, never Unicode symbols | shared (`NotchGlyph`) |

## Window box

The frame of a Niri window, floating or tiled, drawn like the screen frame: a ring around the window, a thin band above (or below) it, and nothing else. It is live in the shell: `WindowBoxes.qml` (one overlay per output, instantiated in `shell.qml`) places a `NotchWindowBand` over each window from the daemon snapshot (a floating window's `layout`: the window rectangle `{x, y, w, h}` and the border width `ring`; a tiled window's `tile`: column, row, tile size and `ring`, from which `WindowBoxes.updateTiles` rebuilds the rectangle: see "Tiled windows" below), and the daemon (`lomo-ctl`) supplies the rest: the ring, as a `window-rule` in `niri/lomo/colors.kdl` (`targets::niri_kdl`), the held Super / Shift / mouse buttons (`daemon/input.rs`, evdev, broadcast as `{"type":"modifiers"}`), and the `closeWindow`, `resizeWindow` (the width in percent; the height stays) and `fullscreenWindow` commands. The gallery shows the shared pieces.

| Part | Spec | Status |
| --- | --- | --- |
| **Ring** | Niri's own `border`, 4px (= `screenFrameThickness`), colour = the notch surface (`theme.bg`); window radius 12 (= `ScreenFrame.cornerRadius`), outer radius 16, so every outline is concentric. Drawn by Niri so it can never lag behind the window, and it stays while the window moves | Niri `window-rule` with no `match` (every window), generated into `niri/lomo/colors.kdl` |
| **Window body** | One tone off the notch surface, so ring and band read as a frame around a card (the notch surface mixed 16% toward the foreground: `CARD_TONE` in `targets/ghostty.rs`; the gallery window background and its sample use the same number). Terminals get it from the Theme Target, in both polarities, and so does Obsidian (see "Obsidian" below). Other apps keep their own background | Theme Target |
| **Band** | 16px strip outside the window (never over its content), the ring's colour; outer corners radius 16 (`windowRadius + ringWidth`), two corner wedges join it to the ring's sides; nothing in it but the three lines: no title, no window data. It stays on an unfocused window, a solid, slightly greyer tone like the ring (`UNFOCUSED_RING_TONE`, never a transparency: the pieces overlap and would stack into dark hairlines) | shared (`NotchWindowBand`) |
| **Lines** | 16×4 `radius: height / 2`, left to right: `fg` toggles half / full width (24 long while half), `secondary` goes fullscreen, `accent` (the strongest) closes. Under the pointer a line widens to a 26×12 pill with no icon; hit area 30×16. Lines exist only on the focused window | shared (`NotchWindowLine`) |
| **Tooltip** | (`NotchTooltip`) Below the band, over the top of the window: label + `NotchKeycap` per key (`Mod C` for close, `Mod ⇧ F` for fullscreen; the resize line always shows `Mod F`, because the click runs `lomo-ctl window maximize` like the key: "Full width" from any width, "Half width" once full; it toggles a floating window between the two, and maximizes the column of a tiled one); a line clears only a tooltip it set, so moving between lines keeps it; a click, a hidden band (`shown: false`) or a lost focus clears it, since the pointer stays over the line and no "exit" arrives | shared (`NotchWindowBand`) |
| **Hiding** | The band is a separate surface and cannot follow a moving window, and tiled positions are a model, so one rule covers every behaviour: while anything happens to any window (a move, resize, scroll, open, close, a Super+Shift or Super+mouse gesture and 500ms after it, a workspace switch, the overview) every band is hidden (200ms fade, sinking 5px toward the window; also while the open notch covers it), and all return together (240ms fade) once things are still. A hidden band also stops taking the pointer; Niri's own ring is untouched | `WindowBoxes.qml` |


### Text and icon sizes (`objects/theme/data/metrics.json`)

One file sets the text and icon sizes of everything themed so far: the notch, the terminal and Obsidian. `objects/uikit/qml/NotchMetrics.qml` (a singleton that watches the file, so the notch repaints at once) gives the shared widgets their sizes; `lomo-ctl theme apply` writes the same numbers into the Ghostty theme (`font-size`) and the Obsidian snippet (`--n-text-*`, `--n-icon-*`, and Obsidian's own `--font-ui-*`). Change a number there and all three follow (re-run `theme apply` for the terminal and Obsidian). `obsidian.textBoost` adds px to every text role of that app only (icons and the notch keep the shared numbers). The `--n-*` levels and sizes live in `targets/notch_tokens.rs`, shared by every app dressed in the kit. The file is linked at `~/.config/lomo/metrics.json`; a missing file means the built-in defaults, which a test keeps equal to the shipped file and to the defaults in `NotchMetrics.qml`.

| Role | px | Where the notch uses it |
| --- | --- | --- |
| `text.title` | 14 | `NotchPanelHeader` title |
| `text.body` | 11 | `NotchListRow` title, `NotchButton`, `NotchSegmentedControl`, `NotchTile` title, picker rows |
| `text.caption` | 10 | header subtitle, `NotchPill`, `NotchTile` status |
| `text.micro` | 9 | `NotchListRow` detail, `NotchSectionLabel` |
| `text.field` | 12 | `NotchTextField` |
| `icon.large` / `tab` | 16 / 15 | header buttons / header tabs |
| `icon.medium` / `button` / `small` / `tiny` | 14 / 13 / 12 / 11 | tiles, rows and fields / buttons / segments / pills |
| `icon.bar` / `barActive` | 18 / 20 | `NotchIconBar` |
| `terminal.fontSize` | 12 pt | Ghostty |

New widgets take their sizes from `NotchMetrics`, never a literal. Only the shared `Notch*` widgets above read it so far; the panels' own local sizes are still literals.

### Obsidian

A third-party app dressed in the same structure, as a CSS snippet generated by `lomo-ctl theme apply` (`targets/obsidian.rs`, `obsidian_ui.rs`, `obsidian_notch.css`) and repainted live. A window is not the notch, so its levels are not the notch's: they start from the window body (the terminal's background, `CARD_TONE` off the notch surface) and each is a tone of it, raised or sunk by a fixed amount, so **no block has the colour of the notch** (a test enforces it, in both polarities). Fills are **flat**: a level is told apart by tone alone, never by a gradient or a hairline, which read as glass. The colours are `--n-*` variables written by `notch_vars`; `--n-window` equals the terminal background (a test).

| Level | Token | In Obsidian |
| --- | --- | --- |
| Window body | `window` | the whole window, 10px padding and gaps |
| L1 block, radius 16 | `block` | left sidebar, editor, right sidebar |
| L2 card, radius 14 | `card` | properties, callouts (tinted by their own colour), tables, diagrams, the vault switcher, menus, modals, the command palette |
| L2 well, radius 10 / 14 | `well` | code blocks, inline code (8), inputs, icon-bar tracks |
| L3 control, radius 10 | `*-hover`, `*-accent` | tabs (30 high, active = `block-accent` + accent label, sidebar tabs get the 10×2 dash), explorer rows, icon buttons, buttons, switches 34×20 |

Geometry: header rows are 46px (8px padding, 30px items on one centre line), everything inside a block is inset 8px, and a view's actions are an icon bar (`NotchIconBar`: a well 38 high with 44×32 segments of radius 8) under the header, in both sidebars. Radii are 16 / 14 / 10 / 8 only. Named colours (`--color-red` … `--color-pink`): red is `error`, the rest are OKLCH with the accent's lightness and chroma. Chrome icons are Material Symbols Rounded (a system font), not Lucide.

Chosen for Obsidian, not part of the kit: the status bar shows only on hover, the inline title is hidden (the tab carries the name), properties are one wrapping line inside their card.

### Fullscreen window

Niri draws a fullscreen window over every Top-layer surface, so the notch and the bands cannot be reached while one is up. The notch itself therefore lives on the Overlay layer and tucks itself away (a slide up, `islandInset` in `shell.qml`) while a fullscreen window is up; `FullscreenNotch.qml` (instantiated in `shell.qml`) puts a small notch-shaped pill on the Overlay layer of that output, hanging from the top edge: a 4px strip at the top centre brings it in (a 64×3 hairline hints at it), it leaves 700 ms after the pointer does. Buttons, left to right: exit fullscreen (`fullscreenWindow`), close (`accent`, `closeWindow`), and, on the output the real notch lives on, the real notch. That last one slides the real notch back down (`root.notchOverFullscreen`) as the pill slides up; the notch goes back under the window 1.5 s after no panel is open and the pointer is away from it, or as soon as the window is no longer fullscreen. A window counts as fullscreen when it is the focused one on an active workspace and its tile covers the output (Niri's IPC has no flag for it). The surface's input mask is the strip and the pill only; everything else passes through to the window.

| Piece | Spec | |
| --- | --- | --- |
| **Hang** | A notch silhouette hanging from the top edge: 38 high, body with bottom radius 16 between two concave ears of radius 12 (the geometry of `Island.qml` at rest, and its ear path: change one, change the other), the notch surface, the workspace strip's accent→secondary bar 3px high along the bottom; it sizes itself around the row of slots inside | shared (`NotchHang`) |
| **Strip slot** | 30×22, `radius: 8`, `softClear` at rest and `softHover` under the pointer; a mark drawn as 2px strokes with round ends (`exit`, `close`, `expand`), `fg` by default, `accent` for close | shared (`NotchStripSlot`) |

### Tiled windows

Niri 26.04 reports no screen position for a tiled window, so `WindowBoxes.updateTiles` rebuilds it: columns side by side `gap` (16, Niri's default) apart, the active column (`workspaces[].activeWindowId`) kept fully visible with the least scroll and a `gap` margin (`center-focused-column "never"`), Niri keeping the view relative to that column, tiles stacked in a column from `workTop` (the notch bar's exclusive zone, `barZone` in `shell.qml`) plus `gap`. The band sits in the 16px gap above the tile, so it needs `gap == bandHeight`. A view scroll moves every column of the workspace, so the band of each moved window hides for `tiledSettleMs` (380) instead of `floatingSettleMs` (200). The model cannot know everything (a resize that drags the left edge, a touchpad scroll, the first look at a workspace), so once the windows have settled (`calibrateDelayMs`) it is **calibrated from the screen**: `lomo-rowscan` reads one row through the top of the active tile's ring, where each visible tile is a run of the notch surface colour, and the model's position for the active column is replaced by the measured one when it differs by more than 1.5px (nothing changes if no run of the right width is found: a window in front, a preview). The band hides while it is corrected. `calibrate` needs `~/.local/bin/lomo-rowscan` (a `home.file` entry in `objects/shell/nix/module.nix`).

A tiled band is hidden while a floating window covers it (`covered`), and a band that shows a tooltip is lifted above the others (`z`), so a floating window's tooltip is never drawn behind a tiled band.

The air between the notch and the windows is `barClearance` (10px) in `shell.qml`, part of `barZone`.

**Whole-pixel tiles.** A client's size is a whole number of logical pixels, but a tile is the working area minus the gaps. When that is fractional (864 - 42 - 32 = 790.4 at scale 1.25) the window is smaller than the ring's inside and half a physical pixel of the background shows between them, as a dark line on the bottom edge. `barZone` is chosen so the tile height is a whole number on the laptop; another monitor needs its own value.

## Interaction states (all widgets)

| State | Rule |
| --- | --- |
| Rest | `softCard` (cards) or `softClear` (ghost buttons). Animate colors with `softClear`, never `"transparent"` |
| Hover | `softHover`, no outline, no scale jump |
| Pressed | scale `0.98` (tiles, cards), `0.92` (icon buttons), `0.9` (round transport buttons); 110–140ms `OutCubic` |
| Keyboard focus | `1.5px theme.accent` outline (`theme.danger` on destructive); sliders get the 3px left accent bar; never dim the unfocused siblings |
| Active / selected | `softAccent` background + accent glyph; filled `accent` only for the primary action or an active tile badge |
| Disabled / unavailable | `opacity` 0.38 (buttons) to 0.45 (tiles); no hover, no click |
| Danger | `softDanger` rest, `danger` text/border, always hold-to-confirm when irreversible |

## Keyboard conventions

- Arrows move focus spatially without selecting; inside sliders `←/→` change the value.
- Rows that both toggle and drill down (Wi-Fi, Bluetooth, NordVPN, Volume, Microphone): **`Space` toggles/mutes, `Enter` opens the sub-view.**
- Pickers: `↑/↓` move, `Space`/`Enter` select, `Esc` goes back one level, `?` toggles the footer.
- Every shortcut shown in the footer must work, and every footer entry matches the focused context. A sub-view publishes its own `hintRows` (from its mode, focused row and capabilities: Wi-Fi list / details / form, VPN section, an expanded service, an armed action) and the panel footer binds to them; the panel height uses the same row count (`NotchFormat.hintFooterHeight`). The shared rows live in `NotchFormat` (`tabsHintRow`, `searchHintRows`).
- **Auto-repeat.** Only the arrows repeat while a key is held (`NotchFormat.isNavKey`); every other key acts once, in the panel's `handleKeyPressed` and in each sub-view's, and `Esc` in `Island.qml`. `qml-lint` requires `if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;` in every `NotchControl*`/`NotchMonitor*` `handleKeyPressed`.
- **Irreversible actions arm, then confirm** (`NotchArm`): Kill (process list), Quit (System Tray app), Forget (Wi-Fi network, Bluetooth device), stop/restart (Services), enabling NordVPN's Kill Switch. The first press (or click) arms a target by identity (pid, address, unit, never a row number), the same key on the same target confirms; any other key, `Esc`, or the pointer leaving a pointer-armed target cancels. The footer then names only the confirming key. Hold-to-confirm (750 ms) covers the Power tiles, ReLomo included.
- **System Tray keys**: `↵`/`O` open the app, `M` its menu, `K`/`X`/`Del` quit (closes the app's window, or opens its menu to pick Quit when it has no window). The app list is exactly as tall as its rows; an app's native menu takes the 300 px sub-view body. Third-party tray icons sit on `trayIconPlate` (dark in Light, since they are drawn for a dark panel).
- **Gallery coverage.** The mock has no tray items, Bluetooth adapter or Wi-Fi device: the Tray menu, Quit armed and Bluetooth Forget states are checked on the live notch (`lomo-panel`), the rest have a Panels row.
- **Who owns the keys.** The island owns them unless a text field has focus; a field that has focus gets every key first (`NotchTextField.keyPressed`). A tab that needs Tab and the digits for itself sets `capturesKeys` (`Island.panelOwnsKeys` then forwards them to `handleKeyPressed`). Handing the keys over from a field is `focusRestoreRequested()`; the way back is `focusField()`.
- **Specific key handlers win.** In QML `Keys.onReturnPressed`, `onDownPressed` and the like take the event before `Keys.onPressed` and accept it. A component that must offer keys to its owner first handles them all in one `Keys.onPressed` (as `NotchTextField` does).
- **Hover and keyboard share one selection**, and hover selects only when the pointer moved (compare the scene position): rows that reflow or scroll under a resting pointer must not steal the keyboard selection.

## Clock panel structure

Tabs **Today · Wellbeing · Launcher** (`IslandClockPanel.qml`, with `IslandClock{Today,Weather,Calendar,Places,Event,Launcher}.qml` as local views). Today is a weather hero plus a month card whose footer (arrow on the left) opens Calendar; the hero opens Weather. Depth is at most three levels (Today → Weather → Places, Today → Calendar → New event) and `Esc` goes up one level. Date helpers live in the `NotchDates` singleton (day keys `YYYY-MM-DD`, ISO weeks, Italian holidays, place wall clocks, quick-add parsing). Actions in this panel are `NotchIconButton`s, never labelled buttons.

**Wellbeing tab.** The main page is the Focus timer, three states of one card: setup (a session name is required, a length, the play button), running (countdown, the name, only `+1 min` and `Stop`, or `Skip break` during a break) and the Manual wait (one start button). Two rows open the sub-views. **Focus** has the segments *History* (stats, a banded 7-day chart against the previous week, sessions grouped by day with their names) and *Rules* (rows that say what happens and when, Auto/Manual timer ends, break lengths, a schedule ending in a "Next: ..." line). **Screen time** has *Day* (banded hours against yesterday, focus sessions underlined, click an hour to filter the apps) and *Week* (the chosen week always against the current one, arrows and an 8-week strip). State lives in `IslandWellbeing.qml` (timer, rules, idle pause, schedule, mute while focusing, look-away reminders), grouping helpers in the `NotchWellbeing` singleton, views in `IslandClock{Wellbeing,Focus,FocusRules,ScreenTime}.qml`. Focus time is the time the timer ran (idle pauses are not counted); while a focus runs, notifications are held and summarised when it ends. The daemon owns the data (`focusLog`, `focusHistory`, `wellbeingRulesGet/Set`, `screenTimeGet`) and records the focused app from Niri; the shell only reports idleness (`wellbeingIdle`).

**Launcher tab.** The daemon's app search (`search` / `searchResults`) shown as **Grid** (two large cards: cover, name, window count, the two action icons under the text) or **List** (rows shaped like the Power pills: cover left, name and status centre, the two action icons stacked on the right). An icon-only segmented switch next to the field picks the view and the choice is remembered in `$XDG_CACHE_HOME/lomo/launcher-view.json` (the gallery never writes it). The hovered or keyboard-selected item shows its actions as `NotchIconButton`s, never labelled buttons: **Focus** (or **Open** when the app is not running) and **New window**. Under the list, only when the app has windows, a strip shows one card per open window (title, workspace; the focused one is marked) to focus a precise window. Previews of the windows are not possible: Niri 26.04 does not expose window capture to Quickshell 0.3.0 (`ScreencopyView` reports a non-capturable source) and `screenshot-window` would overwrite the clipboard. An app runs when a compositor window's app id equals its desktop entry id (or resolves to it through `DesktopEntries.heuristicLookup`); with nothing typed, running apps are listed first. Hover selects only when the pointer actually moves, so results that reflow under a resting pointer never steal the keyboard selection. Super+Space (`lomo-ctl launcher toggle`, the runtime trigger file) opens this tab, and the old hex popout is gone. Keyboard focus follows one rule: the search field has it on open and while typing; arrows, `⇥` or hovering a card hand it to the island (`navMode`), so the shortcut keys and `?` (the hint footer) work from the keyboard alone, and typing a character or `⌫` returns to the field. `Esc` goes up one level (window strip, list, field), then clears the field, then closes. Keys: `↵` Focus / Open (the app's most recent window), `⇧+↵` New window (the daemon's `launch`), `⇥` into the window strip (`←→` pick, `↵` focus, `⇥`/`Esc` back), arrows move, `⌃+G` Grid / List. The hint footer lists them all. `NotchTextField.keyPressed` gives an owner the key before the field's own handling.

## Decisions applied

Taken from the review of the first gallery (all applied in code):

1. **Segmented control**: one shared `NotchSegmentedControl` in the Theme-panel look (32px `softDeep` track, 8px segments, `softAccent` active, optional icons, `focusedIndex`, tint override for Paper). Used by Clock tabs, Theme polarity, Studio variant/contrast, Paper style.
2. **Radii**: 14 / 10 / 8 scale (see Layout rules); the former 13, 12, 11, 9 and 7 were mapped onto it.
3. **Icon wells**: 26×26 radius 8 (the former 24 and 28 wells were resized).
4. **Components extracted**: `NotchTile` (was `BentoConnTile`), `NotchIconBar` (media transport) and `NotchIconButton`. The Power hold-to-confirm tile is still local.
5. **Filled accent**: kept as "one per view"; Theme hero "Edit" stays dark glass.
6. **Footer** follows the focused row (Media volume row: `␣ Mute`, `↵ Output`).
7. **Buttons hug their content** (`NotchButton`); **groups live in blocks** (Studio now has one Style card).
8. **Transport**: one `NotchIconBar` track. **Studio**: image, folder and save are icon buttons in the name bar (no bottom action row). **"ENTER TO APPLY"** pill removed (the footer hint says Enter applies). **Services** actions are icon buttons. **CPU rows** show only the heat band. **System Tray** card adapts to the number of apps.
9. **Button system**: quiet `NotchIconButton`s everywhere an action has a clear icon (Wi-Fi toolbar, NordVPN quick connect or disconnect, CPU group and refresh, Theme "New" as an emphasised plus); labelled buttons only when a word is needed.
10. **Container hierarchy B**: L0 notch body → L1 cards → L2 groups → L3 controls; implemented in `NotchTheme` and applied to every card and group in the panels (fills flat since decision 13).

11. **Clock panel, Today tab**: weather hero + month with an attached footer; Weather (Now · Hourly · 7 days, scrubbable chart), Calendar (Agenda · Day · Tasks, quick add) and Places as sub-views at most two levels deep (`maxViewDepth`); one `NotchTextField` for every input; no labelled buttons. The Wellbeing tab is built (see Clock panel structure); the Launcher tab is built (see Clock panel structure). The idle notch clock stays on local time (the system clock); the place's clock lives in the hero. Events use the user's own zone, so "next event" and the day-timeline marker run on local time while the month "today" follows the place. Holidays are the Italian national ones (hardcoded in `NotchDates`).

12. **Window box**: a ring (Niri border) plus a 16px band with three lines (resize, fullscreen, close), outside the window, in the notch surface colour; the band hides the moment Super is held or a line is clicked, and while any window is moving, opening or closing or a workspace switches; it comes back after a quick check of where the tile really is. The ring never hides.

13. **Flat cards (picked in Open issues: option C).** The L1 card is a flat `softHover` (`NotchTheme.cardFill`), the L2 group a flat `softDeep` (`groupFill`), and `softBorder` is fully transparent: no gradient and no 1px outline anywhere in the shell. The vertical gradient plus translucent hairline was the recipe of a glass surface. `cardGradient` / `groupGradient` remain as flat `Gradient`s so the existing `gradient:` sites follow without edits; widgets that still set `border.width: 1` draw nothing. A level is told apart by its tone, focus by the 1.5px accent ring.

## Adding or changing a widget

1. Check this file and `ls objects/*/qml/Notch*.qml` first, and open the gallery (`lomo-gallery components`) to see the real components.
2. Need a variant? Extend the shared component with a property (as `NotchControlAudioList` got `title`, `showFooter`, `maxRows`, `labelOf`); do not fork it.
3. Need something new? Write it as a **local** component, add its row here with status `local`, and extract it to `Notch*.qml` when a second panel uses it (CODING_STANDARDS: third copy at the latest).
4. Changing a number in this file means changing every widget that uses it in the same commit, and capturing `lomo-snap panel <owner> [tab]` before and after.
5. Adding or changing a panel, tab, sub-view or state means adding or updating its row in the `jumps` list of `UiKitPanels.qml` (a panel state) or a `Specimen` in the fitting `UiKitComponents*.qml` category (a component) in the same change, so the gallery stays the place to check visually what exists. `qml-lint` fails when a shared `Notch*.qml` widget has no specimen or no row in this file.
6. Design proposals and alternatives are shown first in the gallery's **Open issues** view, built with the real components (and the panels' own reply handlers for data), and only implemented in the panels once one is chosen. When decided, the sample is removed from Open issues and the decision is recorded under "Decisions applied".
