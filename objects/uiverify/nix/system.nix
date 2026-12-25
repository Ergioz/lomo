# NixOS half of the `uiverify` object: the `my.uiverify.enable` switch the Host Profile sets; the Home Manager half follows it.
{ lib, ... }:

{
  options.my.uiverify.enable =
    lib.mkEnableOption "the UI verification tools (screenshots, key and pointer input, gallery, e2e) on PATH";
}
