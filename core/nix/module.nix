# Home Manager half of the `core` object: installs the `lomo` dispatcher and the tools it reads manifests with.
#
# `lomo` is a Live Link into the checkout (`core/sh/lomo`), so editing the dispatcher needs no switch;
# `yq-go` reads the `object.toml` manifests.
{ config, lib, pkgs, osConfig, repoRoot, ... }:

let
  cfg = config.my.core;
in
{
  # Set once in the Host Profile (`my.core.enable`, declared by `system.nix`); this half follows it.
  options.my.core.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.core.enable;
    description = "The lomo dispatcher (`lomo <object> <verb>`) and its manifest tooling.";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ pkgs.yq-go ];
    home.file = {
      ".local/bin/lomo".source = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/core/sh/lomo";
    } // lib.genAttrs
      # Repo tools the docs and the gate call by name.
      (map (n: ".local/bin/${n}") [ "lomo-map" "qml-lint" "replace-block" ])
      (target: { source = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/core/sh/${baseNameOf target}"; });
  };
}
