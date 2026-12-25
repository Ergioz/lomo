# Home Manager half of the `spotube` object: the role-based `Music` desktop entry that replaces Spotube's own.
{ config, lib, osConfig, username, ... }:

let
  cfg = config.my.spotube;
in
{
  # Set once in the Host Profile (`my.spotube.enable`, declared by `system.nix`); this half follows it.
  options.my.spotube.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.spotube.enable;
    description = "Spotube Music desktop entry override.";
  };

  config = lib.mkIf cfg.enable {
    xdg.dataFile."applications/spotube.desktop".source =
      config.lib.file.mkOutOfStoreSymlink "/etc/profiles/per-user/${username}/share/applications/spotube.desktop";
    xdg.desktopEntries.spotube = {
      name = "Music";
      genericName = "Music Player";
      comment = "Stream and play music";
      exec = "spotube %U";
      icon = "lomo-app-music";
      terminal = false;
      categories = [ "AudioVideo" "Audio" "Music" "Player" ];
      settings = {
        Keywords = "music;audio;player;songs;spotify;spotube;";
        StartupWMClass = "org-spotube-spotube-MainKt";
      };
    };
  };
}
