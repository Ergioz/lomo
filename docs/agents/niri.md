# Niri facts this repo depends on

Niri 26.04. Read before touching binds, window-rules, window geometry in the shell, or the daemon's compositor state. Each line cost a session to find out.

## What the IPC does not tell you

- **Tiled windows have no screen position.** `tile_pos_in_workspace_view` is `null` for them, even in the overview; floating windows have it. Anything drawn over a tiled window (a band, a badge) cannot be placed from the IPC.
- **No fullscreen or maximized flag** on `Window`. Infer it from the size, or track it yourself.
- **No key or modifier events.** A client without keyboard focus never learns that Super or Shift is held. The daemon reads evdev for this (`objects/lomo-ctl/rs/src/daemon/input.rs`; the user is in the `input` group via `objects/system/nix/core.nix`).
- **Layouts are targets, not animation frames.** A move or resize reports the final rectangle at once while the window springs there, and a pointer drag moves the window every frame. A separate surface (layer-shell) therefore leads or trails the window; hide it while it moves rather than chase it.
- A tiled window reports `pos_in_scrolling_layout` (1-based column, row) and `tile_size`; the screen position is rebuilt in `WindowBoxes.qml` (`docs/notch-ui-kit.md`, "Tiled windows"). `Workspace.active_window_id` names the active column's window.
- `SizeChange::SetProportion(50.0)` takes a percentage, as in `set-window-width 50%`.

## Behaviour that surprises

- **`maximize-column` does nothing on a floating window** (it has no column). `Mod+F` is `lomo-ctl window maximize`, which maximizes the column when tiled and toggles full / half width when floating.
- **Floating windows take their border from a `window-rule`** (`match is-floating=true`), generated into `niri/lomo/colors.kdl` by `lomo-ctl theme apply`.
- **The last matching `window-rule` wins**, and `colors.kdl` is included last, so a rule there overrides `config.kdl` (e.g. the per-app `border { off }`).
- **`focus-follows-mouse` is on.** A pointer that crosses a gap focuses the window under it, including one behind a layer-shell surface that does not cover the gap. Overlap the surface with the window it frames.
- **A fractional tile leaves a dark line.** The tile height is the working area minus the gaps and the layer-shell exclusive zones (rounded to physical pixels); the window is a whole number of logical pixels. If the tile is fractional, half a physical pixel shows the background between window and ring. Make the exclusive zone leave a whole tile (see `barZone`).
- **`horizontal-view-movement` is the column scroll** (focus reaching a cut-off column); `window-movement` moves, `window-resize` resizes. Each overshoots below damping 1.0.
- **Springs:** `damping-ratio` below 1.0 overshoots (the "bounce"), mass is fixed at 1. `window-movement` drives moves, `window-resize` resizes of 10px or more.
- A window the compositor animates may be partly drawn when captured: wait about 0.6s after a resize or move before a screenshot.

## Config files

- `~/.config/niri/config.kdl` is a Home Manager link into the store (a `switch` changes it). `lomo/colors.kdl` is written at runtime and is writable; a `theme apply` rewrites it.
- Check a config without touching the live one: copy `~/.config/niri` (with `cp -rL`) somewhere, edit the copy, run `niri validate -c <copy>/config.kdl`.
- `lomo-click` takes output-local coordinates; `grim -g` takes layout-global ones (see `lomo-grab`).

The window box built on these limits is described in `docs/notch-ui-kit.md` ("Window box").

## Fullscreen and layers

- **Niri hides the Top layer under a fullscreen window**, instantly. Anything that must stay reachable (the notch, a pill, the click-outside backdrop) lives on the Overlay layer; the notch animates itself away and back (`FullscreenNotch.qml`).
- **A layer surface with exclusive keyboard focus makes `focusedWindow` null.** A notch panel takes the keyboard, so "the focused window" vanishes while it is open: use the workspace's `activeWindowId` to find the fullscreen window.
- **Fullscreen reads from the size**: the tile covers the output (`tile_size` equals the output's logical size, ring 0).
- **Overlay layer and exclusive zones**: the notch bar's exclusive zone keeps working on the Overlay layer (tiles keep their height).
