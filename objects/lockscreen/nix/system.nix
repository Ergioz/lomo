# NixOS half of the `lockscreen` object: the greetd greeter (`my.lockscreen.*`).
#
# Exposes:
#   - `my.lockscreen.enable` (default: `my.session.enable`): Configures `greetd` to launch `objects/greeter.qml`
#     inside a minimal Niri greeter compositor (`objects/lockscreen/greeter-niri.kdl`) with the Nix
#     store path for `greeter.qml` substituted and `LOMO_THEME_FILE` wired in.
{ config, lib, pkgs, username, ... }:

let
  cfg = config.my.lockscreen;

  # Immutable store copy of `objects/` (the Quickshell config root) used by the greetd
  # greeter, which runs as the unprivileged `greeter` user before login.
  lomoShellPkg = pkgs.stdenvNoCC.mkDerivation {
    pname = "lomo-shell";
    version = "0.1.0";
    src = ../..;
    dontBuild = true;
    installPhase = ''
      mkdir -p $out
      cp -r . $out/
    '';
  };

  # Substitute the default fallback path in `greeter-niri.kdl` with the immutable
  # Nix store paths for `quickshell`, `objects/greeter.qml`, and `niri`.
  greeterNiriKdl = pkgs.writeText "lomo-greeter-niri.kdl" (
    builtins.replaceStrings
      [ ''spawn-sh-at-startup "quickshell -p \"''${LOMO_GREETER_QML:-/etc/lomo-shell/greeter.qml}\"; niri msg action quit --skip-confirmation"'' ]
      [ ''spawn-sh-at-startup "${pkgs.quickshell}/bin/quickshell -p \"${lomoShellPkg}/greeter.qml\"; ${pkgs.niri}/bin/niri msg action quit --skip-confirmation"'' ]
      (builtins.readFile ../greeter-niri.kdl)
  );

  greeterWrapper = pkgs.writeShellScript "lomo-greeter-session" ''
    export LOMO_GREETER_QML="${lomoShellPkg}/greeter.qml"
    export LOMO_GREETER_USER="${cfg.defaultUser}"
    export LOMO_GREETER_CMD="${cfg.sessionCommand}"
    export LOMO_THEME_FILE="${cfg.themeFile}"
    export QT_QPA_PLATFORM="wayland"
    export XCURSOR_THEME="Bibata-Modern-Ice"
    export XCURSOR_SIZE="24"
    export PATH="${lib.makeBinPath [ pkgs.quickshell pkgs.niri pkgs.coreutils pkgs.systemd ]}:$PATH"
    exec ${pkgs.niri}/bin/niri -c ${greeterNiriKdl}
  '';
in
{
  options.my.lockscreen = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = config.my.session.enable;
      defaultText = lib.literalExpression "config.my.session.enable";
      description = "Enable the Chamfer Hex greetd greeter (`objects/greeter.qml` on Niri).";
    };

    defaultUser = lib.mkOption {
      type = lib.types.str;
      default = username;
      description = "Pre-filled username in the greeter login card.";
    };

    sessionCommand = lib.mkOption {
      type = lib.types.str;
      default = "niri-session";
      description = "Session command launched by greetd after authentication.";
    };

    themeFile = lib.mkOption {
      type = lib.types.str;
      default = "/home/${username}/.cache/theme/current.json";
      description = "Path passed via `LOMO_THEME_FILE` to sync the greeter with the Active Theme.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.greetd = {
      enable = true;
      settings.default_session = {
        user = "greeter";
        command = "${greeterWrapper}";
      };
    };
  };
}
