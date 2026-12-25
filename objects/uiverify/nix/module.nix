# Home Manager half of the `uiverify` object: puts every script of `sh/` on PATH as a Live Link into the checkout.
#
# The scripts keep their own names (`lomo-snap`, `lomo-keys`, ...) because docs, the QML shell and other scripts
# call them by name. A new script dropped into `sh/` is deployed with no list to edit; editing one needs no switch.
{ config, lib, osConfig, repoRoot, ... }:

let
  cfg = config.my.uiverify;
  scripts = builtins.attrNames (builtins.readDir ../sh);
in
{
  # Set once in the Host Profile (`my.uiverify.enable`, declared by `system.nix`); this half follows it.
  options.my.uiverify.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.uiverify.enable;
    description = "The UI verification tools (screenshots, key and pointer input, gallery, e2e) on PATH.";
  };

  config = lib.mkIf cfg.enable {
    home.file = lib.genAttrs (map (n: ".local/bin/${n}") scripts) (path:
      { source = config.lib.file.mkOutOfStoreSymlink "${repoRoot}/objects/uiverify/sh/${baseNameOf path}"; });
  };
}
