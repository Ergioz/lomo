# Home Manager half of the `windowbox` object: puts its helper scripts (`lomo-float`, `lomo-frames`, `lomo-rowscan`) on PATH.
#
# `lomo-rowscan` is read by the window boxes (`WindowBoxes.qml`) to find a tiled window on screen, so it must be on
# PATH whenever the shell runs. The scripts are Live Links into the checkout.
{ config, lib, osConfig, repoRoot, ... }:

let
  cfg = config.my.windowbox;
  scripts = builtins.attrNames (builtins.readDir ../sh);
in
{
  # Set once in the Host Profile (`my.windowbox.enable`, declared by `system.nix`); this half follows it.
  options.my.windowbox.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.windowbox.enable;
    description = "The window box helper scripts on PATH.";
  };

  config = lib.mkIf cfg.enable {
    home.file = lib.genAttrs (map (n: ".local/bin/${n}") scripts) (path:
      { source = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/objects/windowbox/sh/${baseNameOf path}"; });
  };
}
