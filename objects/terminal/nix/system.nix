# NixOS half of the `terminal` object: the `my.terminal.enable` switch the Host Profile sets; the Home Manager half follows it.
{ lib, ... }:

{
  options.my.terminal.enable =
    lib.mkEnableOption "Ghostty terminal configuration wired to the lomo theme";
}
