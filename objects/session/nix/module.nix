# Home Manager half of the `session` object: the lomo-shell wiring, the Live Links and the two user services.
#
# Exposes:
#   - `my.session.enable` (follows the NixOS half): Wires `lomo-shell` QML, `objects/theme/data/palettes`, and user
#     systemd services (`lomo-ctl-daemon.service` and `lomo-shell.service`).
#   - `my.session.liveReload` (default `true`): Uses Live Links (`mkOutOfStoreSymlink`
#     into the checkout) for zero-rebuild UI, Palette, and Niri hot-reload;
#     setting `false` falls back to immutable Nix store links.
#   - `my.session.repoPath`: Local checkout path used when `liveReload = true`
#     (defaults to `repoRoot`, defined once in `flake.nix`). Also exported as `LOMO_ROOT`
#     to the user session and to both user services.
{ config, lib, pkgs, inputs, osConfig, repoRoot, ... }:

let
  cfg = config.my.session;
  system = pkgs.stdenv.hostPlatform.system;
  lomoCtlPkg = inputs.self.packages.${system}.lomo-ctl;
  mkLink = relPath: storeSrc:
    if cfg.liveReload
    then config.lib.file.mkOutOfStoreSymlink "${cfg.repoPath}/${relPath}"
    else storeSrc;
in
{
  options.my.session = {
    # Set once in the Host Profile (`my.session.enable`, declared by `system.nix`); this half follows it.
    enable = lib.mkOption {
      type = lib.types.bool;
      default = osConfig.my.session.enable;
      description = "lomo-shell and lomo-ctl user services, Live Links, and Palette wiring.";
    };

    liveReload = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = ''
        Link lomo-shell QML, theme palettes, and Niri config files directly to the
        local checkout (`LOMO_ROOT`) via `mkOutOfStoreSymlink` for instant live
        editing without rebuilding NixOS. Set to `false` for immutable Nix store links.
      '';
    };

    repoPath = lib.mkOption {
      type = lib.types.str;
      default = repoRoot;
      description = "Absolute path to the local checkout used by Live Links; exported as LOMO_ROOT.";
    };
  };

  config = lib.mkIf cfg.enable {
    # Link `objects/` (the Quickshell root) and `objects/theme/data/palettes/` into `~/.config/` (Live Link or store copy).
    xdg.configFile = {
      # The Quickshell config root is `objects/` (entry `objects/shell.qml`); `~/.config/lomo-shell`
      # keeps its name so the service and the scripts do not change.
      "lomo-shell".source = mkLink "objects" ../..;
      "lomo/palettes".source = mkLink "objects/theme/data/palettes" ../../theme/data/palettes;
      # The text and icon sizes shared by the notch, the terminal and Obsidian (read by the shell
      # through `NotchMetrics.qml`, and by `lomo-ctl theme apply`).
      "lomo/metrics.json".source = mkLink "objects/theme/data/metrics.json" ../../theme/data/metrics.json;

      # Ensure `lomo-ctl` resolves palettes through `~/.config/lomo/palettes` so both
      # `liveReload = true` and `liveReload = false` work identically.
      "environment.d/20-lomo.conf".text = ''
        LOMO_PALETTE_DIR=%h/.config/lomo/palettes
        LOMO_ROOT=${cfg.repoPath}
      '';
    };

    # Fish and every login shell (scripts, agents) read the checkout path from here.
    home.sessionVariables.LOMO_ROOT = cfg.repoPath;

    # --- lomo-ctl Daemon (Niri IPC stream + Launcher index) ---
    systemd.user.services.lomo-ctl-daemon = {
      Unit = {
        Description = "lomo-ctl headless Niri IPC and launcher daemon";
        PartOf = [ "graphical-session.target" ];
        After = [ "graphical-session.target" ];
      };
      Service = {
        Type = "simple";
        Environment = [
          "LOMO_PALETTE_DIR=%h/.config/lomo/palettes"
          "LOMO_ROOT=${cfg.repoPath}"
          "LOMO_BASE_ICONS_DIR=${pkgs.vimix-icon-theme.override { colorVariants = [ "standard" ]; }}/share/icons"
          "LOMO_ICONS_DIR=%h/.local/share/lomo-icons"
          # Tools the notch telemetry shells out to, pinned here so the daemon
          # does not depend on the PATH imported from the graphical session.
          # Keep in sync with `HELPER_TOOLS` in objects/lomo-ctl/rs/src/daemon.rs.
          "PATH=${lib.makeBinPath (with pkgs; [ iw iproute2 iputils networkmanager zenity coreutils util-linux curl ])}:/run/wrappers/bin:%h/.nix-profile/bin:/etc/profiles/per-user/%u/bin:/run/current-system/sw/bin"
        ];
        ExecStart = "${lomoCtlPkg}/bin/lomo-ctl daemon";
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };

    # --- lomo-shell (Quickshell HUD: Top Bar, Notch, Wallpaper, Popouts, Lockscreen) ---
    systemd.user.services.lomo-shell = {
      Unit = {
        Description = "lomo-shell custom Chamfer Hex Niri HUD";
        PartOf = [ "graphical-session.target" ];
        Wants = [ "lomo-ctl-daemon.service" ];
        After = [ "graphical-session.target" "lomo-ctl-daemon.service" ];
      };
      Service = {
        Type = "simple";
        Environment = [
          "LOMO_PALETTE_DIR=%h/.config/lomo/palettes"
          "LOMO_ROOT=${cfg.repoPath}"
        ];
        ExecStart = "${pkgs.quickshell}/bin/quickshell -p %h/.config/lomo-shell";
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install = {
        WantedBy = [ "graphical-session.target" ];
      };
    };
  };
}
