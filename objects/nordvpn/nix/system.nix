# NixOS half of the `nordvpn` object: the official NordVPN client, its group, loose RPF for NordLynx and the `nordvpnd` daemon.
#
# Exposes:
#   - `my.nordvpn.enable`: Official NordVPN client (from nixpkgs-unstable),
#     group permissions, loose RPF for NordLynx, and `nordvpnd` daemon
{ config, lib, pkgs-unstable, username, ... }:

let
  cfg = config.my.nordvpn;
  nordvpn = pkgs-unstable.nordvpn;
in
{
  options.my.nordvpn.enable = lib.mkEnableOption "NordVPN client and background daemon (nordvpnd)";

  config = lib.mkIf cfg.enable {
    # NordLynx (WireGuard) routes unmarked traffic via table 205 while outgoing
    # transport packets use fwmark 0xe1f1; strict RPF drops incoming responses.
    networking.firewall.checkReversePath = "loose";

    environment.systemPackages = [ nordvpn ];

    users.groups.nordvpn = { };
    users.users.${username}.extraGroups = [ "nordvpn" ];

    systemd.tmpfiles.rules = [
      "d /run/nordvpn 2770 root nordvpn -"
    ];

    systemd.services.nordvpnd = {
      description = "NordVPN daemon";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "simple";
        ExecStart = "${nordvpn}/bin/nordvpnd";
        Restart = "on-failure";
        RestartSec = 5;
        KillMode = "process";
      };
    };
  };
}
