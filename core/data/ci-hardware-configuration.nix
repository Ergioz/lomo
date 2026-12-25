# Stand-in hardware for `core/sh/ci-host`: just enough for a Host Profile to evaluate on a machine that is not NixOS. Never built.
{
  fileSystems."/" = { device = "/dev/disk/by-label/nixos"; fsType = "ext4"; };
  fileSystems."/boot" = { device = "/dev/disk/by-label/boot"; fsType = "vfat"; };
  nixpkgs.hostPlatform = "x86_64-linux";
}
