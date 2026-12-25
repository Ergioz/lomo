# Home Manager half of the `tubehaus` object: the `tubehaus` launcher and the role-based `Video` desktop entry.
{ config, lib, pkgs, osConfig, username, ... }:

let
  cfg = config.my.tubehaus;

  tubehausLauncher = pkgs.writeShellScriptBin "tubehaus" ''
    exec librewolf "http://tubehaus.localhost:8480" "$@"
  '';
in
{
  # Set once in the Host Profile (`my.tubehaus.enable`, declared by `system.nix`); this half follows it.
  options.my.tubehaus.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.tubehaus.enable;
    description = "TubeHaus web launcher and Video desktop entry.";
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ tubehausLauncher ];
    xdg.dataFile."applications/tubehaus.desktop".source =
      config.lib.file.mkOutOfStoreSymlink "/etc/profiles/per-user/${username}/share/applications/tubehaus.desktop";
    xdg.desktopEntries.tubehaus = {
      name = "Video";
      genericName = "Video Player";
      comment = "Watch videos and subscriptions";
      exec = "tubehaus %U";
      icon = "lomo-app-video";
      terminal = false;
      categories = [ "AudioVideo" "Video" "Player" ];
      settings = {
        Keywords = "video;youtube;player;subscriptions;tubehaus;";
      };
    };
  };
}
