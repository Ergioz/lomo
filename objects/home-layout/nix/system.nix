# NixOS half of the `home-layout` object: the `my.home-layout.enable` switch the Host Profile sets; the Home Manager half follows it.
{ lib, ... }:

{
  options.my.home-layout.enable =
    lib.mkEnableOption "the declared home directory layout (XDG user dirs and standard sub-folders)";
}
