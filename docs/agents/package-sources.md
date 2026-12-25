# Package sources

Three tiers, chosen in `flake.nix`:

- **`nixpkgs`** (`nixos-26.05`): default, via `pkgs.<name>`.
- **`nixpkgs-unstable`**: always-latest tools, via `pkgs-unstable.<name>`. An unfree package from unstable must also be added to `allowUnfreePredicate` in `flake.nix`, or evaluation fails.
- **GitHub flake inputs**: `antigravity-nix`. Update it with `nix flake update antigravity-nix`; every input follows `nixpkgs`.

The default kernel is the LTS `pkgs.linuxPackages` (`objects/system/nix/core.nix`, overridable per Host Profile). Heavy project toolchains live in per-project `devShells` (currently `devShells.lomo-ctl`), not in global system packages (ADR-0003 devShells-first policy).
