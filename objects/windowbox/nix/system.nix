# NixOS half of the `windowbox` object: the `my.windowbox.enable` switch the Host Profile sets; the Home Manager half follows it.
{ lib, ... }:

{
  options.my.windowbox.enable =
    lib.mkEnableOption "the window box helper scripts on PATH";
}
