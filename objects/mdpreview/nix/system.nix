# NixOS half of the `mdpreview` object: the `my.mdpreview.enable` switch the Host Profile sets; the Home Manager half follows it.
{ lib, ... }:

{
  options.my.mdpreview.enable =
    lib.mkEnableOption "`md-preview`, a Markdown (and Mermaid) previewer that opens in LibreWolf";
}
