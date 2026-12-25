# NixOS half of the `networking` object: NetworkManager and the static LAN `/etc/hosts` mappings (`my.networking.*`).
#
# Exposes:
#   - `my.networking.enable`: NetworkManager and static LAN `/etc/hosts` mappings
#   - `my.networking.extraHosts`: the mappings themselves
{ config, lib, local, ... }:

let
  cfg = config.my.networking;
in
{
  options.my.networking = {
    enable = lib.mkEnableOption "NetworkManager and static LAN host mappings";
    extraHosts = lib.mkOption {
      type = lib.types.lines;
      default = local.extraHosts or "";
      description = "Static `/etc/hosts` entries for LAN services; they name private machines, so they come from `local.nix`.";
    };
  };

  config = lib.mkIf cfg.enable {
    networking.networkmanager.enable = true;
    networking.extraHosts = cfg.extraHosts;
  };
}
