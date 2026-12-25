---
status: accepted
---

# Hybrid Quickshell + Headless Rust UI Stack (`lomo-shell` + `lomo-ctl`)

We build the custom Niri desktop interface as a hybrid of **Quickshell 0.3.0 (QML/Qt6)** for all six UI surfaces (`lomo-shell`) and a **single tiny headless Rust binary** (`lomo-ctl`) for Niri IPC, theme management, launcher `.desktop` indexing/frecency, and small missing system helpers (such as NordVPN).

## Context & Empirical Evidence

A throwaway comparative prototype on live Niri 26.04 (preserved on branch `prototype/ui-stack`, commit `7042ea1`, report at `git show prototype/ui-stack:docs/prototype-ui-stack-verdict.md`) measured the Hybrid stack against Pure Rust (`gtk4-rs` + `gtk4-layer-shell`):

- **Edit-to-pixels latency**: `4 ms` (`theme.json`) / `19 ms` (`.qml` hot-reload) vs `1,616 ms` (warm `cargo`) / `4,070 ms` (`nix-shell`) / `~70 s` cold build (84 crates).
- **Startup time**: `232 ms` vs `532 ms`.
- **Memory**: `137 MB RSS / 66 MB PSS` (`quickshell` `135 MB` + Rust helper `2.3 MB`) vs `101 MB RSS / 51 MB PSS`.
- **Chamfer Hex + Blur**: `52 LOC` (`QtQuick.Shapes` `Shape.CurveRenderer` + native `BackgroundEffect.blurRegion`) vs `395 LOC` imperative Cairo with no client `ext-background-effect-v1` API in GTK4.
- **NixOS rebuild weight**: `pkgs.quickshell` is cached on `cache.nixos.org` (`0 s` local C++ builds), QML edits need zero rebuilds, and the minimal Rust helper compiles in `6.48 s` cold (`11` crates).

## Considered Options

1. **Hybrid: Quickshell (QML) + minimal headless Rust (`lomo-ctl`)** *(chosen)*
2. **Pure Quickshell (QML + shell/JS scripts)**: avoids Rust, but leaves Niri event-stream IPC, launcher frecency, and atomic multi-target theming as fragile JS/shell glue.
3. **Pure Rust (`gtk4-rs` / `iced`)**: loses sub-20 ms UI hot-reload, lacks client `ext-background-effect-v1` blur in GTK4, and forces building/maintaining 7 desktop protocols from scratch.
4. **Re-implementing Quickshell services in Rust**: rejected because Quickshell 0.3.0's built-in modules (`Bluetooth`, `Networking`, `NotificationServer`, `SystemTray`, `Mpris`, `Pipewire`, `UPower`, `Greetd`, `Pam`) are already compiled C++ sharing one Qt D-Bus/event loop. Moving them to Rust (`zbus`, `pipewire-rs` + `clang`/`bindgen`, `DBusMenu`) would inflate the Rust dependency graph from ~10–25 crates to 150+, add JSON IPC serialization overhead, and slightly increase RAM.

## Consequences

- **Strict service boundary**: `lomo-shell` uses Quickshell's native C++ modules for Bluetooth, Wi-Fi, Audio/PipeWire, MPRIS, SystemTray, Notifications, UPower, Greeter, PAM, and BackgroundEffect. `lomo-ctl` stays small and strictly headless (Niri `niri-ipc` event stream over Unix socket, `theme import`/`apply`, `.desktop` fuzzy/frecency index, and missing system helpers).
- **Chamfer Hex blur clipping**: Passing a rectangular `Region { item: panel }` to `BackgroundEffect.blurRegion` bleeds frosted blur into the 4 beveled corners. `lomo-shell` must generate a 1px-stepped `wl_region` scanline stack matching the 45° chamfers (validated in `prototype/ui-stack:prototype-ui-stack/hybrid-quickshell/shell/ChamferBlurRegion.qml`).
- **Popout memory discipline**: Secondary surfaces (Launcher; Control Center and Theme panel now live in the notch panels) are lazy-loaded via QML `Loader` so idle RAM stays bounded.
