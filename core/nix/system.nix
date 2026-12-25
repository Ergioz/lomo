# NixOS half of the `core` object: the `my.core.enable` switch the Host Profile sets; the Home Manager half follows it.
{ lib, ... }:

{
  options.my.core.enable =
    lib.mkEnableOption "the lomo dispatcher (`lomo <object> <verb>`) and its manifest tooling";
}
