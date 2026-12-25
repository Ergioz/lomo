# NixOS half of the `shell` object: the `my.shell.enable` switch the Host Profile sets; the Home Manager half follows it.
{ lib, ... }:

{
  options.my.shell.enable =
    lib.mkEnableOption "Fish, Bash, Direnv, Git, fonts, wallpapers, and seeded tool configs";
}
