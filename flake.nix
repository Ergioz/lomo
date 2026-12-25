{
  description = "Modular, multi-host NixOS & Home Manager configuration (Laptop + Desktop) powered by Niri and lomo-shell";

  inputs = {
    # Primary package repository (NixOS 26.05 channel)
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # Unstable channel used selectively for bleeding-edge packages (e.g., nordvpn v6.x with GUI)
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # Home Manager for declarative user environment, dotfiles, and user systemd services
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Google Antigravity CLI (coding agent)
    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, nixpkgs-unstable, home-manager, antigravity-nix, ... }@inputs:
    let
      system = "x86_64-linux";

      # The one place that says where the checkout lives. Everything else reads
      # `repoRoot` (Nix modules) or `LOMO_ROOT` (Fish, scripts, QML, Rust, Python).
      repoDir = "lomo";

      pkgs = nixpkgs.legacyPackages.${system};

      # Objects found from their `object.toml` (`core/nix/discover.nix`): their Nix modules join the
      # host builds below without being listed anywhere.
      discovered = import ./core/nix/discover.nix { lib = nixpkgs.lib; root = ./.; };

      # The Host Profiles live where the `system` manifest says (`hosts`), nowhere else is the folder named.
      systemObject = builtins.head (builtins.filter (o: o.manifest.name == "system") discovered.objects);
      hostsDir = systemObject.dir + "/${systemObject.manifest.hosts}";

      # Every folder in the Host Profiles is a host named after the folder: `laptop` and `desktop` are the author's hand-written
      # ones (the public export leaves them out), the rest come from the installer (`objects/system/data/host-template/`).
      # The folder does not exist in the public copy until the installer makes the first host.
      hostNames = nixpkgs.lib.optionals (builtins.pathExists hostsDir)
        (builtins.attrNames (nixpkgs.lib.filterAttrs (_: kind: kind == "directory") (builtins.readDir hostsDir)));

      # Force a full evaluation of a host configuration without building it:
      # coercing `drvPath` evaluates the whole module tree, and discarding the
      # string context keeps the check derivation itself trivial.
      evalCheck = name: host:
        pkgs.runCommand "check-eval-${name}"
          {
            drvPath = builtins.unsafeDiscardStringContext host.config.system.build.toplevel.drvPath;
          }
          ''
            echo "${name}: $drvPath" > $out
          '';

      # Selective nixpkgs-unstable instance with an explicit unfree allowlist.
      # Add package names to the list below if you need more unfree packages from unstable.
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfreePredicate = pkg:
          builtins.elem (nixpkgs.lib.getName pkg) [
            "nordvpn"
            "claude-code"
            "obsidian"
          ];
      };

      # Host Profile builder on top of the opt-in Feature Module tree (every object's `nix/system.nix` and `nix/module.nix`,
      # found from its `object.toml`, ADR-0003). Exposed as `lib.mkHost`, so another flake can keep its own settings and
      # hosts outside this repository:
      #   hostName  the configuration's name, passed to every module
      #   hostDir   the Host Profile folder (`default.nix` and `hardware-configuration.nix`)
      #   local     the settings that differ between people, shaped like `local.nix`; modules read them as `local`
      mkHost = { hostName, hostDir, local }:
        let
          username = local.username;
          specialArgs = {
            inherit inputs pkgs-unstable username hostName local;
            repoRoot = "/home/${username}/${repoDir}";
          };
        in
        nixpkgs.lib.nixosSystem {
          inherit system specialArgs;
          modules = [
            hostDir
          ]
          ++ discovered.systemModules
          ++ [
            # Native Home Manager integration (runs automatically during `nixos-rebuild switch`)
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              # Automatically backs up existing unmanaged files instead of failing the build
              home-manager.backupFileExtension = "hm-backup";
              home-manager.extraSpecialArgs = specialArgs;
              home-manager.users.${username} = {
                imports = discovered.homeModules;
                # Base user metadata: the one thing every object's Home Manager half assumes.
                home.username = username;
                home.homeDirectory = "/home/${username}";
                home.stateVersion = "26.05";
                programs.home-manager.enable = true;
              };
            }
          ];
        };

      # The hosts kept in this checkout, with its own `local.nix`.
      mkOwnHost = hostName: mkHost {
        inherit hostName;
        hostDir = hostsDir + "/${hostName}";
        local = import ./local.nix;
      };
    in
    {
      lib = { inherit mkHost; };

      # Expose standalone packages if needed (e.g., `nix build .#lomo-ctl`)
      packages.${system} = {
        # Headless theme engine / companion CLI for lomo-shell
        lomo-ctl = pkgs.callPackage ./objects/lomo-ctl/nix/package.nix { };
      };

      # Automated checks for `nix flake check`:
      #   - full evaluation of the Host Profiles kept in the checkout (nothing is built)
      #   - repo lint: module placement, duplicated lines, prototype files
      #   - qml-lint: `core/sh/qml-lint` (qmlformat parse + token, radius, card and
      #     gallery/doc coverage checks) on the QML under objects/ + notch
      #     status-color token guard
      #   - the lomo-ctl package build (the cargo test suite needs a real
      #     matugen and runs in `devShells.lomo-ctl` instead)
      checks.${system} = nixpkgs.lib.genAttrs (map (h: "eval-${h}") hostNames)
        (name: let host = nixpkgs.lib.removePrefix "eval-" name; in evalCheck host self.nixosConfigurations.${host})
      // {

        qml-lint = pkgs.runCommand "qml-lint" { } ''
          # The checks live in core/sh/qml-lint so they also run by hand.
          QMLFORMAT=${pkgs.qt6.qtdeclarative}/bin/qmlformat ${pkgs.bash}/bin/bash ${self}/core/sh/qml-lint ${self}
          echo "qml-lint: ok" > $out
        '';

        repo-lint = pkgs.runCommand "repo-lint" { } ''
          status=0

          # Every object's `nix/` (and `core/nix`) holds Nix modules only: static per-app assets
          # belong in the owning object's data/ (AGENTS.md placement). A missing directory must
          # fail, not pass unseen.
          moduleDirs="${self}/core/nix $(find ${self}/objects -type d -name nix)"
          [ -d ${self}/objects/system/nix ] || { echo "repo-lint: objects/system/nix is missing" >&2; status=1; }
          while IFS= read -r file; do
            echo "repo-lint: static asset inside a module directory: $file" >&2
            status=1
          done < <(find $moduleDirs -type f ! -name '*.nix')

          # A paragraph pasted twice: no long line may repeat inside one
          # document (a re-applied edit leaves exactly this).
          for f in ${self}/*.md ${self}/docs/*.md ${self}/docs/*/*.md; do
            dup="$(awk 'length($0) > 80 && seen[$0]++ { print FNR ": " substr($0, 1, 60) }' "$f")"
            if [ -n "$dup" ]; then
              echo "repo-lint: duplicated long line in $f:" >&2
              echo "$dup" >&2
              status=1
            fi
          done

          # Throwaway UI prototypes must not land in objects/. The uidb object is the exception: its
          # Prototypes tab (UiDbPrototypes.qml) is a permanent view, not a leftover.
          while IFS= read -r file; do
            echo "repo-lint: throwaway prototype file left in objects/: $file" >&2
            status=1
          done < <(find ${self}/objects -type f -name '*Prototype*.qml' ! -path '${self}/objects/uidb/qml/*')

          # A QML file named in the README tree must exist somewhere under objects/ (a deleted
          # or renamed file leaves a dead line behind). Brace groups are skipped.
          for name in $(grep -oE '── [A-Za-z0-9_]+\.qml' ${self}/README.md | sed 's/^── //'); do
            if [ -z "$(find ${self}/objects -type f -name "$name")" ]; then
              echo "repo-lint: README names $name, which does not exist under objects/" >&2
              status=1
            fi
          done

          test "$status" -eq 0
          echo "repo-lint: ok" > $out
        '';

        # Manifests and ownership: `lomo core lint` (every tracked file has exactly one owner).
        objects-lint = pkgs.runCommand "objects-lint" { nativeBuildInputs = [ pkgs.yq-go ]; } ''
          export HOME="$TMPDIR" LOMO_STATE="$TMPDIR/state"
          LOMO_ROOT=${self} ${pkgs.bash}/bin/bash ${self}/core/sh/lomo core lint
          echo "objects-lint: ok" > $out
        '';

        # Shell scripts of every object (`<dir>/sh/`) and of core: shellcheck at warning level. Style
        # findings stay out; a quoting or unused-variable slip fails the build.
        shell-lint = pkgs.runCommand "shell-lint" { nativeBuildInputs = [ pkgs.shellcheck ]; } ''
          cd ${self}
          files=$(grep -lE '^#!/usr/bin/env bash|^#!/bin/bash' install.sh core/sh/* objects/*/sh/* objects/*/*/sh/* 2>/dev/null || true)
          shellcheck -x -S warning $files
          echo "shell-lint: ok" > $out
        '';

        inherit (self.packages.${system}) lomo-ctl;
      };

      # Per the ADR-0003 devShells-first policy the `lomo-ctl` toolchain is
      # not part of the global system packages. Enter with:
      #   nix develop .#lomo-ctl
      # and run `cargo clippy` and the integration suite with `cargo test`
      # from `objects/lomo-ctl/rs/` (mkShell provides the stdenv linker cargo needs).
      devShells.${system}.lomo-ctl = pkgs.mkShell {
        packages = [
          pkgs.rustc
          pkgs.cargo
          pkgs.clippy
          pkgs.matugen
        ];
      };

      # One configuration per Host Profile folder: `sudo nixos-rebuild switch --flake .#<host>`.
      # `laptop` (the author's primary machine) also answers to the alias "nixos", so `--flake .` works while that machine's
      # hostname is still "nixos"; a host really named "nixos" wins over the alias.
      nixosConfigurations =
        nixpkgs.lib.optionalAttrs (builtins.elem "laptop" hostNames) { nixos = mkOwnHost "laptop"; }
        // nixpkgs.lib.genAttrs hostNames mkOwnHost;
    };
}
