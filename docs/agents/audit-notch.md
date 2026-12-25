# Notch audit, one widget menu at a time

Order: Clock, Media, Theme, Battery (all its sub-views, including the System Tray hint bar). Audit the **live notch**, never the gallery alone. The tools and their hazards are in [verify-ui.md](verify-ui.md).

## Per menu

1. **Static rule check**: run `lomo-audit-page <file.qml>` first to catch mechanical `uidb` violations (borders, gradients, `NotchGlyph`, raw `TextInput`, `letterSpacing`, off-scale radii/spacing/pressed-scale, legend truncation, missing `:focus-visible` `keyNav` / `selectedIndex: -1`, icon-only controls without `UiTooltip`) and list every internal sub-mode (`viewMode ===`, `activeSection ===`, `activeService ===`).
2. **Capture** every tab, sub-view, and **every internal sub-mode** printed by `lomo-audit-page` on the live notch (`lomo-snap panel <owner> <numeric-tab> [sub] [out.png]`, `lomo-snap notch` for idle), in Light and Dark; check layout, clipping, alignment, `NotchMediaArt` images. Media needs a player: `lomo-fake-player`. For each list view, verify all **three `:focus-visible` states**: initial open (no focus bar), after `Down` (`2px` left `accent` bar), and after pointer move `> 2px` / click (bar hidden).
3. **Keyboard** (`lomo-keys`): every key of every tab and sub-view (arrows, `Space`/`Enter`, `Tab`, digits, `/`, toggles and destructive actions, `?`, `Esc`). The `NotchHintFooter` exists where needed, writes `"Esc"` (never `⎋`) and lists **only the shortcuts active** on that page and state (capabilities, focused row).
4. **Pointer**: every `MouseArea`, `cursorShape`, stacking, inline hover-gated buttons (they include the button's own `hovered`, or they flicker), sliders, text inputs, `ColorAnimation` (no colour flash on hover or focus). Click for real with `lomo-panel click` (keeps the panel open between calls).
5. **Efficiency**: no Timer, poll, `Process`, 60 FPS animation or image without `sourceSize` running while the panel or tab is closed or hidden.

## Theme menu

Tests change the real theme and the files in `objects/theme/data/palettes/` (Save and Delete write into the checkout, tracked files included).

- **Before the first test**: `lomo-theme-state save`. **After the last**: `lomo-theme-state restore --fix` re-applies the palette and polarity, restores Night/Paper (and the shell's gamma) and reverts any palette file the test added, deleted or changed. `check` only reports.
- **Save/Delete**: give the test theme its own name (`R`, type, `Enter`, then `S`). Before confirming a Delete, capture the panel and read the focused card: two palettes can share a `name`, and the rail sorts by file name (`x-2.json` before `x.json`).
- **Night and Paper**: state lives in `~/.cache/theme/display.json`, the active theme in `~/.cache/theme/current.json`. Night is applied by `wl-gammarelay-rs`: `busctl --user get-property rs.wl-gammarelay / rs.wl.gammarelay Temperature` must read the kelvin shown in the panel (6500 while Auto Schedule is outside its window), `pgrep -a wlsunset` must be empty. Paper is the `lomo-paper-filter` layer (`niri msg layers`).
- **Key routing**: `Island.qml` (`Keys.on*Pressed`) hands every key to the panel's `handleKeyPressed`, `Esc` to `handleEscape`, the close to `onClosed`. Auto-repeat: `lomo-sendkeys hold:<key>:<ms>`.
- **Studio regression**: `LOMO_GALLERY_PALETTE=mono lomo-gallery shot <out.png> panels "Theme › Studio" dark`: a palette saved with the Monochrome scheme must still show coloured scheme tiles and seeds.

## Flow

Report all findings first, split by tab and sub-view (keyboard, pointer/visual, efficiency). Fix only after the user confirms; verify the fixes with fresh live captures and `lomo core gate`. Then the next menu. No commit unless asked.

Done for a menu = every tab and sub-view captured, every key tried, every `MouseArea` read, and each step the session could not do named in the report.

## Battery menu: what each key really does

Run these on disposable targets ([verify-ui.md](verify-ui.md), "Destructive actions"). "Real" means the key changes the machine; note the state before and restore it.

| View | Safe | Real effect (ask first unless a fixture covers it) |
| --- | --- | --- |
| Control overview | arrows, `?`, `Tab`, digits | `␣` on Wi-Fi/Bluetooth/NordVPN, `␣` mute, `←/→` on a slider (volume, brightness), `␣`/`↵` on the profile row |
| Wi-Fi | arrows, `↵` (details/password prompt), `H`, `Esc` | `P`, `␣`, `F`, `T`, scan; never on the connected network |
| Bluetooth | arrows, `?` | `P`, `V`, `R`, `␣`, `T`, `B`, `F` (needs a device) |
| NordVPN | arrows, `/`, `1-3`, `Tab`, `R` | `Q`, `␣`/`↵` on a location or group, every Settings toggle (Kill Switch cuts traffic) |
| Audio / Mic | arrows | `␣`/`↵`, click (changes the default device) |
| CPU / GPU / RAM | arrows, `/`, `G`, `R` | `K`, `↵`, the ✕ button: use the burner |
| Disk | arrows, `/`, `1-2`, `⌫` | `O` opens Thunar |
| Network | arrows, `/`, `1-2`, `R`, `C` | `P` pings, `↵` copies to the clipboard |
| Services | arrows, `/`, `1-3`, `↵` | `S`, `R` on an expanded unit: restart `wireplumber` only |
| System Tray | arrows, `M`, menu navigation | `K`, ✕, `↵`/`O` (activates the app): use the fake tray app |
| Power | arrows, `?` | every action and shortcut: render and code only |

## Checklist added by the Battery audit

- **Hold every one-shot key** (`hold:<key>:<ms>`) and check the action ran once.
- **Capture twice, one poll apart** (2–4 s) on every list: focus, scroll and an open drawer must survive the refresh.
- **Count the rows** of the footer in each state (search focus, armed action, expanded item, empty list) against what the handler really accepts.
- **Compare Light and Dark** for third-party icons and for white knobs.
- **Armed actions**: arm, then `Esc`, another key, and (pointer-armed) leave the control: each must cancel; only the same key or click confirms.
