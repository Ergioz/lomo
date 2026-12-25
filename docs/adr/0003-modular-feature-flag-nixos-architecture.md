---
status: accepted
---

# Modular Feature-Flag NixOS Architecture and Safe Coexistence

*The folder structure below is superseded in part by [ADR-0005](0005-objects-and-the-lomo-dispatcher.md): modules now move into `objects/<name>/`.*

We restructure `nixos-config` around opt-in feature-flag modules (`my.<area>.<feature>.enable` in `modules/`, `my.home.<area>.<feature>.enable` in `home/modules/`), binary-cache-first system defaults (`pkgs.linuxPackages` LTS, project toolchains in per-project `devShells`, uncached apps like Spotube behind opt-in flags), and live hot-reload links (`my.home.ui.liveReload`, defaulting to `true` on both `laptop` and `desktop`). During migration, the new architecture is built and tested via a dedicated `nixosConfigurations.laptop-next` flake output while keeping the legacy `laptop` (`dux-shell`) configuration untouched until cutover.

## Considered Options

1. **Feature-flag modules + `laptop-next` flake output + `liveReload` default `true`** *(chosen)*
2. **NixOS `specialisation.next` inside `laptop`**: alters `laptop`'s boot menu and couples evaluation of the new modular tree into the working legacy profile.
3. **Immutable store links on `desktop` (`liveReload = false`)**: rejected as the default because both `laptop` and `desktop` are edited directly from `~/lomo` (e.g., gaming/Steam tweaks on `desktop`). The boolean flag is still retained so `false` remains available for hermetic/unattended builds.
4. **Global toolchains + `linuxPackages_latest`**: rejected because frequent kernel bumps and large global C/WebKit stacks degrade rebuild times and bloat both hosts.

## Consequences

- **Sub-10s rebuilds on `cache.nixos.org`**: Removing vendored C++/Qt6 `dux-*` inputs, defaulting to LTS `pkgs.linuxPackages` (overridable per host in `hosts/<host>/default.nix`), and moving heavy stacks (Tauri/WebKit, `gcc`, `gnumake`) into `devShells` via `direnv` keeps system evaluations fast and cached.
- **Zero-rebuild UI and theme iteration on both hosts**: With `my.home.ui.liveReload = true`, Home Manager links `ui/` and `theme/` via `mkOutOfStoreSymlink "${config.home.homeDirectory}/lomo/..."`. Both hosts are expected to keep the repository checked out at `~/lomo`.
- **Safe cutover**: `sudo nixos-rebuild test --flake .#laptop-next` validates the full new stack live without modifying bootloader defaults; a reboot restores the current `dux-shell` generation. Once verified, `laptop` and `desktop` switch to the modular tree and `laptop-next`, `vendor/dux-*`, and `custom/` are removed.
