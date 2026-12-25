# Home Manager half of the `nordvpn` object: the role-based `VPN` desktop entry that replaces NordVPN's own.
{ config, lib, osConfig, username, ... }:

let
  cfg = config.my.nordvpn;
in
{
  # Set once in the Host Profile (`my.nordvpn.enable`, declared by `system.nix`); this half follows it.
  options.my.nordvpn.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.nordvpn.enable;
    description = "NordVPN GUI desktop entry override.";
  };

  config = lib.mkIf cfg.enable {
    xdg.dataFile."applications/nordvpn-gui.desktop".source =
      config.lib.file.mkOutOfStoreSymlink "/etc/profiles/per-user/${username}/share/applications/nordvpn-gui.desktop";
    xdg.desktopEntries."nordvpn-gui" = {
      name = "VPN";
      genericName = "VPN Client";
      comment = "Manage VPN connection and privacy settings";
      exec = "nordvpn-gui";
      icon = "lomo-app-vpn";
      terminal = false;
      categories = [ "Network" ];
      settings = {
        Keywords = "vpn;privacy;security;network;nordvpn;";
      };
    };
  };
}
