# NixOS half of the `session` object: the runtime stack of the desktop HUD (`my.session.enable`).
#
# Exposes:
#   - `my.session.enable`: Installs `quickshell` (from nixpkgs binary cache) and
#     `lomo-ctl` (from this flake), providing the runtime stack for `lomo-shell`.
#     The greetd greeter option set (`my.lockscreen.*`) is the `lockscreen` object's.
{ config, lib, pkgs, inputs, ... }:

let
  cfg = config.my.session;
  system = pkgs.stdenv.hostPlatform.system;
  lomoCtlPkg = inputs.self.packages.${system}.lomo-ctl;
in
{
  options.my.session.enable = lib.mkEnableOption "lomo-shell (Quickshell) and lomo-ctl desktop HUD stack";

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      pkgs.quickshell
      lomoCtlPkg
      pkgs.matugen
      pkgs.wl-gammarelay-rs
      pkgs.wlsunset
      pkgs.zenity
    ];
  };
}
