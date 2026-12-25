# NixOS half of the `thunar` object: the Thunar file manager with its plugins, xfconf, gvfs, tumbler and archive support.
#
# Exposes:
#   - `my.thunar.enable`: Thunar file manager with plugins, xfconf, gvfs,
#     tumbler thumbnailing, and archive support (ADR-0004)
{ config, lib, pkgs, ... }:

let
  cfg = config.my.thunar;
in
{
  options.my.thunar.enable = lib.mkEnableOption "Thunar file manager with archive/volume plugins, gvfs, and tumbler";

  config = lib.mkIf cfg.enable {
    programs.thunar = {
      enable = true;
      plugins = with pkgs; [
        thunar-archive-plugin
        thunar-volman
      ];
    };

    programs.xfconf.enable = true;
    services.gvfs.enable = true;
    services.tumbler.enable = true;

    # Archive manager & CLI backends for thunar-archive-plugin (.zip, .7z, .rar, .tar.*)
    environment.systemPackages = with pkgs; [
      file-roller
      p7zip
      zip
      unzip
      unrar
    ];
  };
}
