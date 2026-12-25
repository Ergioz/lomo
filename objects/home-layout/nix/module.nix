# Home directory layout Home Manager Feature Module (`objects/home-layout/nix/module.nix`).
#
# Declares the fixed layout of `~` (plan decision 24): XDG user directories and the
# sub-folders the config relies on (Code, Documents/*, Pictures/*). Desktop, Public and
# Templates point at `$HOME` so no application recreates them. Moving existing data is
# never done here; `lomo home-layout audit` lists what sits outside the layout.
{ config, lib, osConfig, ... }:

let
  cfg = config.my.home-layout;
  home = config.home.homeDirectory;
in
{
  # Set once in the Host Profile (`my.home-layout.enable`, declared by `system.nix`); this half follows it.
  options.my.home-layout.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.home-layout.enable;
    description = "The declared home directory layout (XDG user dirs and standard sub-folders).";
  };

  config = lib.mkIf cfg.enable {
    xdg.userDirs = {
      enable = true;
      createDirectories = true;
      desktop = home;
      publicShare = home;
      templates = home;
      documents = "${home}/Documents";
      download = "${home}/Downloads";
      music = "${home}/Music";
      pictures = "${home}/Pictures";
      projects = "${home}/Code";
      videos = "${home}/Videos";
    };

    home.activation.createHomeLayout = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      for d in Code Documents/Notes Documents/Study Documents/Work Documents/Refs Documents/Old \
               Pictures/Shots Pictures/Walls Pictures/Icons; do
        $DRY_RUN_CMD mkdir -p "${home}/$d"
      done
    '';
  };
}
