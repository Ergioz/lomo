# NixOS half of the `steam` object: the Steam client, 32-bit graphics and GameMode.
#
# Exposes:
#   - `my.steam.enable`: Steam client, 32-bit OpenGL/Vulkan support, and GameMode
{ config, lib, ... }:

let
  cfg = config.my.steam;
in
{
  options.my.steam.enable = lib.mkEnableOption "Steam client, 32-bit graphics support, and GameMode";

  config = lib.mkIf cfg.enable {
    hardware.graphics = {
      enable = true;
      enable32Bit = true;
    };

    programs.steam = {
      enable = true;
      remotePlay.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
    };

    programs.gamemode.enable = true;
  };
}
