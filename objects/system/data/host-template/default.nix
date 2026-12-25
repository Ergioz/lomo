# Host Profile template (`objects/system/data/host-template/default.nix`): what the installer copies to `hosts/<hostName>/`.
#
# It enables the foundation plus the objects listed in `local.nix`, so a new machine needs no hand-written profile. The installer puts the
# machine's own `hardware-configuration.nix` (from `nixos-generate-config`) next to the copy.
{ lib, local, hostName, ... }:

let
  # `"dev.docker"` becomes `my.dev.docker.enable = true`.
  enabled = names: lib.foldl' lib.recursiveUpdate { } (map
    (name: lib.setAttrByPath (lib.splitString "." name ++ [ "enable" ]) true)
    names);
in
{
  imports = [ ./hardware-configuration.nix ];

  networking.hostName = hostName;

  my = enabled ([ "system" "core" "shell" "terminal" "home-layout" ] ++ local.objects);

  # First NixOS release installed on this machine (do not change)
  system.stateVersion = "26.05";
}
