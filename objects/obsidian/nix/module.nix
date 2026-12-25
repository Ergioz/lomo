# Obsidian Feature Module (`objects/obsidian/nix/module.nix`): a vault wired to the lomo theme.
#
# Exposes `my.obsidian.{enable,vaultPath}`. On every switch it seeds the vault's
# `.obsidian/` config where missing (lomo-colors snippet enabled, system polarity, core plugins),
# registers the vault in `obsidian.json` and copies the current snippet, so `lomo-ctl theme apply`
# reaches it and Obsidian repaints live. It also installs the community plugins pinned in
# `seed/plugins.nix`: their code is Nix's (rewritten on every switch), their
# settings (`data.json`) are the user's. Obsidian rewrites the config files itself, so nothing
# else that exists is overwritten. The vault's own structure (folders, templates, agent
# instructions) is not this repo's business. The snippet is generated at runtime and never
# declared here. The `Notes` desktop entry lives in `apps.nix`, the package in
# `objects/system/nix/desktop.nix`.
{ config, lib, pkgs, osConfig, ... }:

let
  cfg = config.my.obsidian;

  # One store directory per plugin with the three release assets, hash-checked.
  pluginDir = p: pkgs.runCommand "obsidian-plugin-${p.id}-${p.version}" { } ''
    mkdir $out
    ${lib.concatStringsSep "\n" (lib.mapAttrsToList (file: hash: ''
      cp ${pkgs.fetchurl {
        url = "https://github.com/${p.repo}/releases/download/${p.version}/${file}";
        inherit hash;
      }} $out/${file}
    '') p.hashes)}
  '';
  plugins = pkgs.linkFarm "obsidian-plugins"
    (map (p: { name = p.id; path = pluginDir p; }) (import ../seed/plugins.nix));
in
{
  # `enable` is set once in the Host Profile (`my.obsidian.enable`, declared by `system.nix`); this half follows it.
  options.my.obsidian = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = osConfig.my.obsidian.enable;
      description = "Obsidian vault seeded for the lomo theme, with pinned community plugins.";
    };
    vaultPath = lib.mkOption {
      type = lib.types.str;
      default = "${config.home.homeDirectory}/Documents/Notes";
      description = "Vault to seed: personal data, so it lives outside this repo.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Obsidian prefers a downloaded `obsidian-<version>.asar` in its config dir over the one in the
    # package when it is not older; a stale copy would hide the patched package asar (see
    # `system.nix`). In-app updates are disabled, so nothing re-creates it.
    home.activation.dropStaleObsidianAsar = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      $DRY_RUN_CMD rm -f ${lib.escapeShellArg config.home.homeDirectory}/.config/obsidian/obsidian-*.asar
    '';

    home.activation.seedObsidianVault =lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      PATH=${lib.makeBinPath [ pkgs.jq pkgs.coreutils ]}:$PATH \
        $DRY_RUN_CMD ${pkgs.bash}/bin/bash ${../sh/lomo-obsidian-seed} \
        ${lib.escapeShellArg cfg.vaultPath} ${../seed} ${plugins}
    '';
  };
}
