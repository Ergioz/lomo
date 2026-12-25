---
status: accepted
---

# Objects with manifests and the `lomo` dispatcher

The repo is organised by **objects** (a unit of study and implementation: LibreWolf, the notch, the home layout), each in `objects/<name>/` with an `object.toml` and one folder per file type. A `lomo <object> <verb>` dispatcher reads the manifests, so an agent works on one object with its own check, verbs, hazards and docs. This supersedes the structure part of [ADR-0003](0003-modular-feature-flag-nixos-architecture.md) (`modules/my/` and `home/modules/` as the only homes of Feature Modules); its opt-in `my.*` options, Host Profiles and Live Links stay.

## Update 2026-12-21: one switch per object

Plan decision 6 is applied: every object that has a Nix half exposes a single `my.<name>.enable`. The NixOS half (`nix/system.nix`) declares it, the Home Manager half (`nix/module.nix`) defaults its own copy from `osConfig`, so a Host Profile sets it once. Sub-options stay with the half that uses them (`my.niri.outputsProfile`, `my.obsidian.vaultPath`, `my.lockscreen.*`, `my.dev.docker.enable`). The foundation is `my.system.enable`; the shared user base (`ui`, `shell`, `terminal`) and the dispatcher keep `my.home.*` until they become objects.

## Considered Options

1. **Manifest per object, flake auto-discovery, `yq` in bash** *(chosen)*. Adding an object edits no other file; the manifest is plain TOML (`builtins.fromTOML` in Nix, `yq` in the dispatcher, so editing it needs no switch).
2. **Keep the flat trees and add a registry file**: every new object edits the registry and every file keeps an implicit owner.
3. **Dispatcher in Rust (`lomo-ctl`)**: more robust parsing, but every change to the dispatcher needs a switch.

## Consequences

- Every tracked file has exactly one owner (an object folder, an `owns` glob, or the implicit `legacy` list while the migration lasts); `lomo core lint` and the `objects-lint` flake check enforce it. The lint turns strict when `core/legacy.toml` is empty.
- `lomo <object> check` replaces the generic gate for day-to-day work; `lomo core gate` stays as the pre-handoff check and runs `lomo core lint`.
- Every call is logged and a green `check` is cached, to cut the tokens spent on repeated output.
- Open until the pilot (plan phases 3 and 4): the MCP adapter. Settled: no QML symlink farm (real files with directory imports); the layer list is frozen and `lomo core lint` enforces the layer direction (rules in `docs/agents/objects.md`).
