---
status: accepted
---

# Two-Stage Static Theme Engine with QML-Safe Canonical Schema

We replace live Matugen execution and chained systemd `.path` watchers with a deterministic two-stage pipeline implemented in `lomo-ctl`: **`lomo-ctl theme import`** runs Matugen once per wallpaper to generate a versioned, hand-editable static palette (`theme/palettes/<name>.json` containing both `dark` and `light` modes), and **`lomo-ctl theme apply <palette> <dark|light>`** renders all enabled Theme Targets in a single pass (~50–150 ms) and writes `~/.cache/theme/current.json`. Desktop, lockscreen, and greeter wallpapers are rendered directly by `lomo-shell` on `WlrLayer.Background` from `current.json`, with no separate wallpaper daemon.

## Considered Options

1. **Matugen-on-import + static curated palettes + single-pass `apply`** *(chosen)*
2. **Runtime Matugen + systemd `.path` units (legacy Dux pipeline)**: non-deterministic across Matugen updates, uneditable when contrast is poor, and triggers cascading background services on every switch.
3. **Separate wallpaper daemon (`swww` / `swaybg`)**: adds an extra process and state sync surface when `lomo-shell` already owns `WlrLayer.Background`, Lockscreen, and Greeter.
4. **Raw Material 3 `on_*` keys in palette JSON with runtime translation**: rejected to avoid maintaining two token vocabularies.

## Consequences

- **Canonical QML-safe camelCase schema**: QML `JsonAdapter` interprets keys matching `on<Capital>` (such as `onPrimary` or `onSurface`) as signal handlers, breaking reactive binding. Both `theme/palettes/<name>.json` and `~/.cache/theme/current.json` therefore share one flat camelCase schema using `*Fg` naming (`bg`, `surface`, `surfaceHigh`, `fg`, `fgMuted`, `accent`, `accentFg`, `secondary`, `secondaryFg`, `border`, `borderMuted`, `error`, `errorFg`, plus `ansi[0..15]`) under `dark` and `light`, alongside top-level metadata (`name`, `wallpaper`, `scheme`).
- **Zero `.path` cascades**: `dms-colors.json`, the 4 systemd `.path` units, `dux-restore-wallpaper.service`, and `pywalfox-sync.service` are eliminated. Expensive side effects (such as `gtk-update-icon-cache` for Papirus icons) run only when the accent hex or polarity hash actually changes.
- **Instant UI repaint**: `lomo-shell` watches `~/.cache/theme/current.json` via `FileView` + `JsonAdapter`, repainting the HUD and crossfading the `WlrLayer.Background` wallpaper in <10 ms.
