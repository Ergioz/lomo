# NixOS half of the `librewolf` object: the `my.librewolf.enable` switch the Host Profile sets; the Home Manager half follows it.
{ lib, ... }:

{
  options.my.librewolf.enable =
    lib.mkEnableOption "declarative LibreWolf browser with its extensions, kit stylesheets and hot reload";
}
