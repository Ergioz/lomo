# NixOS half of the `obsidian` object: the `my.obsidian.enable` switch the Host Profile sets, and the Obsidian package; the Home Manager half follows the switch.
#
# Obsidian comes from unstable: the pinned community plugins need a recent app (`minAppVersion` in
# `seed/plugins.nix`), and Obsidian updates fast. The package is patched in one place: the asar's
# `starter.js` (vault picker) and `help.js` (help window) get `js/starter-theme.js` prepended, because those
# windows never load vault snippets, so without it they keep Obsidian's stock greys. The hook reads the live
# snippet from `~/.config/obsidian/snippets` at every start, so they follow the theme. `app.js` (the vault and the
# settings popout) gets `js/vault-theme.js`: text action buttons become icon buttons. All three share `js/button-icons.js`.
{ config, lib, pkgs, pkgs-unstable, ... }:

let
  obsidian = pkgs-unstable.obsidian.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.asar ];
    postInstall = (old.postInstall or "") + ''
      asar=$out/share/obsidian/obsidian.asar
      work=$(mktemp -d)
      asar extract "$asar" "$work/app"
      for f in starter help; do
        cat ${../js/button-icons.js} ${../js/starter-theme.js} "$work/app/$f.js" > "$work/$f.js"
        mv "$work/$f.js" "$work/app/$f.js"
      done
      cat ${../js/button-icons.js} ${../js/vault-theme.js} "$work/app/app.js" > "$work/app.js"
      mv "$work/app.js" "$work/app/app.js"
      rm "$asar"
      asar pack "$work/app" "$asar"
    '';
  });
in
{
  options.my.obsidian.enable =
    lib.mkEnableOption "Obsidian vault seeded for the lomo theme, with pinned community plugins";

  config = lib.mkIf config.my.obsidian.enable {
    environment.systemPackages = [ obsidian ];
  };
}
