# lomo

Declarative multi-host NixOS and Home Manager configuration for `laptop` and `desktop`, centered on a custom Niri desktop environment (`lomo-shell`), a deterministic theme pipeline, and feature-flagged host profiles.

## Language

### Hosts & Configuration

**Host Profile**:
A machine-specific entrypoint declaring hardware configuration and the set of enabled Feature Modules for a single physical machine (`laptop` or `desktop`).
_Avoid_: Machine config, host file

**Feature Module**:
An opt-in NixOS or Home Manager subsystem toggled via a declarative `my.<name>.enable` flag (an object's NixOS half declares it, its Home Manager half follows it).
_Avoid_: Plugin, component, addon

**Live Link**:
A mutable filesystem link pointing directly into the local `~/lomo` checkout so edits take effect immediately without rebuilding NixOS.
_Avoid_: Symlink hack, dev link, out-of-store link

### Desktop UI

**lomo-shell**:
The custom Niri HUD user interface covering the top bar and center notch, launcher, control center (in the notch battery panel), notifications and OSD, theme panel, lockscreen, and greeter.
_Avoid_: Custom UI, HUD shell, DMS, Dux Shell

**lomo-ctl**:
The companion headless daemon and command-line tool that feeds compositor state, launcher search, theme operations, and system helpers to `lomo-shell`.
_Avoid_: HUD daemon, helper binary, backend

**Chamfer Hex**:
The visual design language of `lomo-shell`, characterized by 45-degree beveled corners, 1px borders, accent hairlines, frosted backdrop blur, and monospace typography.
_Avoid_: Cyberpunk UI, hex theme, HUD style

**Window Box**:
The frame `lomo-shell` draws around a floating window: a ring (Niri's own border) in the notch surface colour plus a thin band above or below the window with the close, resize and fullscreen lines. Documented in `docs/notch-ui-kit.md`.
_Avoid_: Titlebar, window decoration, CSD

### Theming

**Palette**:
A versioned, human-editable color specification associated with a wallpaper, containing both a `dark` and a `light` semantic token set.
_Avoid_: Theme file, colorscheme, matugen output

**Active Theme**:
The currently applied combination of a Palette and a polarity (`dark` or `light`), persisted as the single runtime source of truth for `lomo-shell` and external applications.
_Avoid_: Current colors, live theme, runtime state

**Theme Target**:
An application or desktop subsystem that receives rendered configuration output when an Active Theme is applied.
_Avoid_: App theme, sink, consumer
