# NixOS half of the `dev` object: the development base, Docker and global Node.js (`my.dev.*`).
#
# Follows a `devShells`-first minimalism policy (ADR-0003):
#   - `my.dev.enable`: `nix-ld` minimal runtime libraries, `direnv`, `git`,
#     ELF/archive helpers, and AI coding CLIs (`agy`, `claude`, `vibe`).
#     Heavy per-project toolchains (Rust, Node, Python, C/C++, Tauri/WebKit)
#     live in per-project `flake.nix` `devShells` instead of global packages.
#   - `my.dev.docker.enable`: Docker daemon and `docker` group membership.
#   - `my.dev.node.enable`: Global Node.js + npm (opt-out from the devShells-first
#     policy for projects that need npm outside a nix-shell, e.g. Cardfolio).
{ config, lib, pkgs, pkgs-unstable, inputs, username, ... }:

let
  baseCfg = config.my.dev;
  dockerCfg = config.my.dev.docker;
  nodeCfg = config.my.dev.node;
in
{
  options.my.dev = {
    enable = lib.mkEnableOption "minimal devShells-first development base (direnv, nix-ld, coding CLIs)";
    docker.enable = lib.mkEnableOption "Docker container daemon";
    node.enable = lib.mkEnableOption "global Node.js 22 + npm in system packages";
  };

  config = lib.mkMerge [
    (lib.mkIf baseCfg.enable {
      # Minimal nix-ld library set for prebuilt binaries and native Python wheels.
      programs.nix-ld.enable = true;
      programs.nix-ld.libraries = with pkgs; [
        stdenv.cc.cc.lib
        zlib
        libffi
        openssl
      ];

      environment.variables.LD_LIBRARY_PATH =
        pkgs.lib.makeLibraryPath config.programs.nix-ld.libraries;

      environment.systemPackages = with pkgs; [
        direnv
        git
        ripgrep
        patchelf
        file
        unzip
        zstd

        # Coding agent CLIs
        inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity-cli
        pkgs-unstable.claude-code
        pkgs-unstable.mistral-vibe
      ];
    })

    (lib.mkIf dockerCfg.enable {
      virtualisation.docker.enable = true;
      users.users.${username}.extraGroups = [ "docker" ];
    })

    (lib.mkIf nodeCfg.enable {
      environment.systemPackages = [ pkgs.nodejs_22 ];
    })
  ];
}
