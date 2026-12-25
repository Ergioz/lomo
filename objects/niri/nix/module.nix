# Home Manager half of the `niri` object: Niri config, GTK3/4, XDG Portals & Zed Feature Module.
#
# Respects `my.session.liveReload`: when `true`, Niri config files are linked via
# Live Links into `~/lomo`; when `false`, they come from the Nix store.
{ config, lib, osConfig, username, hostName, ... }:

let
  cfg = config.my.niri;
  uiCfg = config.my.session;
  mkLink = relPath: storeSrc:
    if uiCfg.liveReload
    then config.lib.file.mkOutOfStoreSymlink "${uiCfg.repoPath}/${relPath}"
    else storeSrc;

  outputsRelPath =
    if cfg.outputsProfile == "laptop"
    then "objects/niri/data/outputs-laptop.kdl"
    else "objects/niri/data/outputs-desktop.kdl";

  outputsStoreSrc =
    if cfg.outputsProfile == "laptop"
    then ../data/outputs-laptop.kdl
    else ../data/outputs-desktop.kdl;
in
{
  imports = [ ./entries.nix ];

  options.my.niri = {
    # Set once in the Host Profile (`my.niri.enable`, declared by `system.nix`); this half follows it.
    enable = lib.mkOption {
      type = lib.types.bool;
      default = osConfig.my.niri.enable;
      description = "Niri compositor dotfiles, GTK3/4 lomo CSS, XDG portals, and Zed config.";
    };

    outputsProfile = lib.mkOption {
      type = lib.types.enum [ "laptop" "desktop" ];
      default = if hostName == "laptop" then "laptop" else "desktop";
      description = "Which Niri monitor outputs profile to link into `~/.config/niri/lomo/outputs.kdl`.";
    };
  };

  config = lib.mkIf cfg.enable {
    # --- Default Applications & MIME Associations ---
    xdg.mimeApps = {
      enable = true;
      defaultApplications = {
        "x-scheme-handler/http" = [ "librewolf.desktop" ];
        "x-scheme-handler/https" = [ "librewolf.desktop" ];
        "x-scheme-handler/chrome" = [ "librewolf.desktop" ];
        "text/html" = [ "librewolf.desktop" ];
        "application/x-extension-htm" = [ "librewolf.desktop" ];
        "application/x-extension-html" = [ "librewolf.desktop" ];
        "application/x-extension-shtml" = [ "librewolf.desktop" ];
        "application/xhtml+xml" = [ "librewolf.desktop" ];
        "application/x-extension-xhtml" = [ "librewolf.desktop" ];
        "application/x-extension-xht" = [ "librewolf.desktop" ];
        "application/pdf" = [ "org.gnome.Papers.desktop" ];
        "image/avif" = [ "org.gnome.Loupe.desktop" ];
        "image/bmp" = [ "org.gnome.Loupe.desktop" ];
        "image/gif" = [ "org.gnome.Loupe.desktop" ];
        "image/heic" = [ "org.gnome.Loupe.desktop" ];
        "image/heif" = [ "org.gnome.Loupe.desktop" ];
        "image/jpeg" = [ "org.gnome.Loupe.desktop" ];
        "image/jxl" = [ "org.gnome.Loupe.desktop" ];
        "image/png" = [ "org.gnome.Loupe.desktop" ];
        "image/svg+xml" = [ "org.gnome.Loupe.desktop" ];
        "image/tiff" = [ "org.gnome.Loupe.desktop" ];
        "image/webp" = [ "org.gnome.Loupe.desktop" ];
        "x-scheme-handler/antigravity" = [ "antigravity.desktop" ];
      };
    };

    # --- GNOME/GTK Settings (dconf) ---
    # `color-scheme` and `gtk-theme` (`adw-gtk3-dark` / `adw-gtk3`) are deliberately omitted:
    # `lomo-ctl theme apply` writes both at runtime so dark and light polarities switch cleanly.
    dconf.settings = {
      "org/gnome/desktop/interface" = {
        font-name = "Google Sans Flex 11";
        monospace-font-name = "Google Sans Code 11";
        icon-theme = "Lomo-Material";
      };
      "org/gnome/desktop/a11y/interface".reduced-motion = "no-preference";
    };

    xdg.configFile = {
      # --- Niri Configuration (Live Link or Store Link) ---
      "niri/config.kdl".source = mkLink "objects/niri/data/config.kdl" ../data/config.kdl;
      "niri/lomo/binds.kdl".source = mkLink "objects/niri/data/binds.kdl" ../data/binds.kdl;
      "niri/lomo/outputs.kdl".source = mkLink outputsRelPath outputsStoreSrc;

      # --- GTK 3 & GTK 4 Notch UI Kit Styling (driven by `lomo-ctl theme apply`) ---
      "gtk-4.0/gtk.css".text = ''
        @import url("lomo/colors.css");

        scale highlight, progressbar progress, levelbar block.filled { background-color: @n_accent; }
        notebook > header.top > tabs > tab:checked { box-shadow: inset 0 -2px @n_accent; }
        checkbutton check:checked, radio:checked, switch:checked { background-color: @n_accent; color: @n_accent_fg; }
      '';

      "gtk-3.0/gtk.css".text = ''
        @import url("lomo/colors.css");
        ${lib.optionalString (config.my.thunar.enable or false) ''@import url("lomo/thunar.css");''}

        /* Shared Notch UI Kit flat chrome for GTK3 apps and xdg-desktop-portal-gtk FileChooser */
        menu,
        .menu,
        .context-menu,
        popover.background {
          background-color: @n_card;
          color: @n_fg;
          border: none;
          border-radius: 14px;
          padding: 6px;
          box-shadow: 0 6px 20px rgba(0, 0, 0, 0.28);
        }

        menu menuitem,
        .menu menuitem,
        .context-menu menuitem {
          border-radius: 8px;
          padding: 6px 10px;
          color: @n_fg;
        }

        menu menuitem:hover,
        .menu menuitem:hover,
        .context-menu menuitem:hover {
          background-color: @n_card_hover;
          color: @n_fg;
        }

        menu separator,
        .menu separator,
        .context-menu separator {
          background-color: @n_border;
          min-height: 1px;
          margin: 4px 8px;
        }

        tooltip,
        tooltip.background {
          background-color: @n_card;
          color: @n_fg;
          border: none;
          border-radius: 8px;
          box-shadow: 0 4px 12px rgba(0, 0, 0, 0.24);
        }

        tooltip > box {
          padding: 4px 8px;
        }

        scrollbar,
        scrollbar trough {
          background-color: transparent;
          border: none;
        }

        scrollbar slider {
          background-color: @n_border;
          border: none;
          border-radius: 999px;
          min-width: 6px;
          min-height: 6px;
          margin: 2px;
        }

        scrollbar slider:hover,
        scrollbar slider:active {
          background-color: @n_muted;
        }

        filechooser {
          background-color: @n_window;
          color: @n_fg;
        }

        filechooser placessidebar,
        filechooser placessidebar list {
          background-color: @n_block;
          color: @n_fg;
        }

        filechooser placessidebar row {
          border-radius: 10px;
          margin: 1px 6px;
        }

        filechooser placessidebar row:hover {
          background-color: @n_block_hover;
        }

        filechooser placessidebar row:selected {
          background-color: @n_block_accent;
          color: @n_accent;
        }

        scale highlight, progressbar progress, levelbar block.filled { background-color: @n_accent; }
        checkbutton check:checked, radio:checked, switch:checked { background-color: @n_accent; color: @n_accent_fg; }
      '';

      # `gtk-theme-name` is deliberately omitted here so GTK3 follows `dconf`
      # (`/org/gnome/desktop/interface/gtk-theme`, written by `lomo-ctl theme apply`)
      # and switches live between `adw-gtk3-dark` and `adw-gtk3`.
      "gtk-3.0/settings.ini".text = ''
        [Settings]
        gtk-font-name=Google Sans Flex 11
        gtk-icon-theme-name=Lomo-Material
      '';

      "gtk-4.0/settings.ini".text = ''
        [Settings]
        gtk-font-name=Google Sans Flex 11
        gtk-monospace-font-name=Google Sans Code 11
        gtk-icon-theme-name=Lomo-Material
      '';

      # --- XDG Desktop Portal for Niri (ADR-0004: FileChooser=gtk, ScreenCast=gnome) ---
      "xdg-desktop-portal/niri-portals.conf".text = ''
        [preferred]
        default=gnome;gtk
        org.freedesktop.impl.portal.Access=gtk
        org.freedesktop.impl.portal.Notification=gtk
        org.freedesktop.impl.portal.Secret=gnome-keyring
        org.freedesktop.impl.portal.ScreenCast=gnome
        org.freedesktop.impl.portal.FileChooser=gtk
      '';

      # --- Qt6 Platform Theme ---
      "environment.d/90-qt-gtk.conf".text = ''
        QT_QPA_PLATFORMTHEME=gtk3
        QT_QPA_PLATFORMTHEME_QT6=gtk3
      '';

      # --- Zed Editor Configuration (`Lomo Dark` / `Lomo Light` from `lomo-ctl theme apply`) ---
      "zed/settings.json".text = builtins.toJSON {
        preferred_line_length = 1000;
        relative_line_numbers = "enabled";
        autosave = {
          after_delay = {
            milliseconds = 2000;
          };
        };
        ui_font_size = 18.0;
        buffer_font_size = 17.0;
        auto_update = true;
        telemetry = {
          diagnostics = false;
          metrics = false;
          anthropic_retention = false;
        };
        theme = {
          mode = "system";
          dark = "Lomo Dark";
          light = "Lomo Light";
        };
        ui_font_family = "Google Sans Flex";
        buffer_font_family = "Google Sans Code";
        mermaid_font_family = "Google Sans Flex";
        soft_wrap = "editor_width";
      };
    };
  };
}
