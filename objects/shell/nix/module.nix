# Home Manager half of the `shell` object: Fish, Bash, Direnv, Git, fonts, wallpapers and the seeded tool configs.
#
# Manages:
#   - Git identity (from `local.nix`)
#   - Fish interactive shell with `lomo_accent` prompt (from `fish/conf.d/lomo-colors.fish`)
#     and `nix-ld` Python venv auto-patching
#   - Bash & Direnv (`nix-direnv` + `nix-ld` venv wrappers)
#   - Custom Google Sans / Google Sans Code fonts + fontconfig
#   - Wallpapers, icon templates (`~/.local/share/lomo-icons`) and mutable seeds
{ config, lib, pkgs, osConfig, username, repoRoot, local, ... }:

let
  cfg = config.my.shell;

  # A file of `home/assets/<kind>/`, or the one of the same name in `local.<kind>` when `local.nix` names a folder of its own.
  asset = kind: name:
    let own = (local.${kind} or (../../../home/assets + "/${kind}")) + "/${name}"; in
    if builtins.pathExists own then own else ../../../home/assets + "/${kind}/${name}";

  # Seeded configs that apps rewrite themselves (copied once if absent, left writable).
  # A seed whose file is not in the checkout is skipped: the public export leaves out the author's own tool configs.
  seeds = lib.filterAttrs (_: builtins.pathExists) {
    ".claude/CLAUDE.md" = asset "seeds" "claude/CLAUDE.md";
    ".claude/settings.json" = asset "seeds" "claude/settings.json";
    ".vibe/config.toml" = asset "seeds" "vibe/config.toml";
    ".vibe/AGENTS.md" = asset "seeds" "vibe/AGENTS.md";
    ".vibe/hooks.toml" = asset "seeds" "vibe/hooks.toml";
    ".vibe/hooks/guard-rm-rf.py" = asset "seeds" "vibe/hooks/guard-rm-rf.py";
    ".config/qt6ct/qt6ct.conf" = asset "seeds" "qt6ct/qt6ct.conf";
  };

  # `@HOME@` in a seed becomes the home directory of whoever runs the activation.
  seedCommands = lib.concatStringsSep "\n" (lib.mapAttrsToList (dest: src: ''
    if [ ! -e "$HOME/${dest}" ]; then
      run mkdir -p "$(dirname "$HOME/${dest}")"
      run ${pkgs.bash}/bin/bash -c '${pkgs.gnused}/bin/sed "s|@HOME@|$HOME|g" "$1" > "$2"' _ ${src} "$HOME/${dest}"
    fi
  '') seeds);

  # Every image of `home/assets/wallpapers/`, or of `local.wallpapers` (and of its `Icons/` folder, when there is one),
  # lands in `~/Pictures`. The palettes name them there.
  wallpaperDir = local.wallpapers or ../../../home/assets/wallpapers;
  imagesIn = dir: lib.optionalAttrs (builtins.pathExists dir)
    (lib.filterAttrs (_: kind: kind == "regular") (builtins.readDir dir));
  pictureLinks = destDir: dir: lib.mapAttrs'
    (name: _: lib.nameValuePair "Pictures/${destDir}/${name}" { source = dir + "/${name}"; })
    (imagesIn dir);
in
{
  # Set once in the Host Profile (`my.shell.enable`, declared by `system.nix`); this half follows it.
  options.my.shell.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.shell.enable;
    description = "Fish, Bash, Direnv, Git, fonts, wallpapers, and seeded tool configs.";
  };

  config = lib.mkIf cfg.enable {
    programs.git = {
      enable = true;
      settings = {
        # An empty value leaves it unset: git then asks for it at the first commit.
        user = lib.filterAttrs (_: v: v != "") {
          name = local.git.name;
          email = local.git.email;
        };
        init.defaultBranch = "main";
      };
    };

    home.file = {
      ".npmrc".text = ''
        prefix=/home/${username}/.npm-global
      '';

      # Minimal app SVG icon templates consumed by `lomo-ctl theme apply` (`Lomo-Material` target)
      ".local/share/lomo-icons".source = ../../../home/assets/icons;

    }
    # Curated light/dark wallpapers and the avatar images, one link per file found
    //pictureLinks "Walls" wallpaperDir // pictureLinks "Icons" (wallpaperDir + "/Icons");

    xdg.configFile = {
      "environment.d/10-local-bin.conf".text = ''
        PATH=%h/.local/bin:''${PATH}
      '';

      "fontconfig/fonts.conf".text = ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <!-- sans-serif and monospace come from fonts.fontconfig.defaultFonts (objects/system/nix/core.nix) -->
          <alias binding="strong">
            <family>system-ui</family>
            <prefer>
              <family>Google Sans Flex</family>
              <family>Google Sans</family>
            </prefer>
          </alias>
          <alias binding="strong">
            <family>ui-sans-serif</family>
            <prefer>
              <family>Google Sans Flex</family>
              <family>Google Sans</family>
            </prefer>
          </alias>
          <match target="pattern">
            <test qual="any" name="family"><string>ui-monospace</string></test>
            <edit name="family" mode="prepend" binding="strong"><string>Google Sans Code</string></edit>
          </match>
          <match target="pattern">
            <test qual="any" name="family"><string>terminal</string></test>
            <edit name="family" mode="prepend" binding="strong"><string>Google Sans Code</string></edit>
          </match>
        </fontconfig>
      '';
    };

    home.activation.seedMutableConfigs = lib.hm.dag.entryAfter [ "writeBoundary" ] seedCommands;

    programs.bash = {
      enable = true;
      initExtra = ''
        export PATH="$HOME/.local/bin:$PATH"
      '';
    };

    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
      stdlib = ''
        _nixld_venv() {
          local d="$1" p nixld
          nixld="$(readlink -f /lib64/ld-linux-x86-64.so.2 2>/dev/null)"
          [ -n "$nixld" ] || return 0
          for p in "$d"/bin/python*; do
            [ -f "$p" ] || continue
            [ -z "$(readlink "$p" 2>/dev/null)" ] || continue
            chmod u+w "$p" 2>/dev/null
            patchelf --set-interpreter "$nixld" "$p" 2>/dev/null
          done
          return 0
        }

        _nixld_venv_cmd() {
          local real="$1"; shift
          if [ "$1" = "-m" ] && [ "$2" = "venv" ]; then
            shift 2
            case " $* " in *" --copies "*) ;; *) set -- --copies "$@" ;; esac
            command "$real" -m venv "$@"
            local rc=$? d="" a
            for a in "$@"; do case "$a" in -*) ;; *) d="$a" ;; esac; done
            [ -n "$d" ] && [ -d "$d" ] && _nixld_venv "$d"
            return $rc
          fi
          command "$real" "$@"
        }

        python()     { _nixld_venv_cmd python "$@"; }
        python3()    { _nixld_venv_cmd python3 "$@"; }
        python3.14() { _nixld_venv_cmd python3.14 "$@"; }

        uv() {
          command uv "$@"
          local rc=$? d=".venv" a p target
          if [ "$1" = "venv" ]; then
            shift
            for a in "$@"; do case "$a" in -*) ;; *) [ -d "$a" ] && d="$a" ;; esac; done
          fi
          if [ -d "$d" ]; then
            for p in "$d"/bin/python*; do
              [ -e "$p" ] || continue
              if [ -L "$p" ]; then
                target="$(readlink -f "$p")"
                [ -f "$target" ] || continue
                cp --remove-destination "$target" "$p" 2>/dev/null || continue
              fi
            done
            _nixld_venv "$d"
          fi
          return $rc
        }
      '';
    };

    programs.fish = {
      enable = true;

      shellAliases = {
        nrs-laptop = "lomo session switch laptop";
        nrs-desktop = "lomo session switch desktop";
      };

      interactiveShellInit = ''
        set -U fish_greeting

        fish_add_path ~/.npm-global/bin
        fish_add_path ~/.local/bin

        # Minimal prompt in the active `lomo-ctl` accent color
        # (populated by `conf.d/lomo-colors.fish`).
        function fish_prompt
            set -l accent '#7aa2f7'
            if set -q lomo_accent
                set accent $lomo_accent
            end
            set_color $accent
            printf '%s' (prompt_pwd)
            set_color normal
            printf ' > '
        end

        function _nixld_venv
            set -l d $argv[1]
            set -l nixld (readlink -f /lib64/ld-linux-x86-64.so.2 2>/dev/null)
            if test -z "$nixld"
                return 0
            end
            for p in $d/bin/python*
                if test -f $p; and test -z (readlink $p 2>/dev/null)
                    chmod u+w $p 2>/dev/null
                    patchelf --set-interpreter $nixld $p 2>/dev/null
                end
            end
            return 0
        end

        function _venv_dir_from_args
            set -l d ""
            for a in $argv
                if not string match -q -- '-*' $a
                    set d $a
                end
            end
            echo $d
        end

        function _venv_args
            set -l rest
            for a in $argv
                if test "$a" != "-m"; and test "$a" != "venv"
                    set -a rest $a
                end
            end
            if not contains -- --copies $rest
                set rest --copies $rest
            end
            printf '%s\n' $rest
        end

        function python
            if contains -- -m $argv; and contains -- venv $argv
                set -l rest (_venv_args $argv)
                command python -m venv $rest
                set -l rc $status
                set -l d (_venv_dir_from_args $rest)
                if test -n "$d"; and test -d "$d"
                    _nixld_venv $d
                end
                return $rc
            end
            command python $argv
        end

        function python3
            if contains -- -m $argv; and contains -- venv $argv
                set -l rest (_venv_args $argv)
                command python3 -m venv $rest
                set -l rc $status
                set -l d (_venv_dir_from_args $rest)
                if test -n "$d"; and test -d "$d"
                    _nixld_venv $d
                end
                return $rc
            end
            command python3 $argv
        end
      '';
    };
  };
}
