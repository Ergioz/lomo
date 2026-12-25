# Home Manager half of the `thunar` object: Notch UI Kit stylesheet, xfconf layout, custom actions, bookmarks and MIME association of the Thunar file manager.
#
# Replaces `dux-files` (ADR-0004) with:
#   - Live-Linked Notch UI Kit GTK3 stylesheet (`~/.config/gtk-3.0/lomo/thunar.css`)
#   - Declarative mouse-first + full-keyboard Thunar 4.20 xfconf settings
#   - Declarative custom context-menu actions (`~/.config/Thunar/uca.xml`)
#   - Declarative GTK3 sidebar bookmarks (`~/.config/gtk-3.0/bookmarks`)
#   - Default `inode/directory` MIME association
#   - Role-based desktop entry (`Files`) matching the minimal icon theme
{ config, lib, pkgs, osConfig, username, ... }:

let
  cfg = config.my.thunar;
  uiCfg = config.my.session;
  homeDir = config.home.homeDirectory;
  mkLink = relPath: storeSrc:
    if uiCfg.liveReload
    then config.lib.file.mkOutOfStoreSymlink "${uiCfg.repoPath}/${relPath}"
    else storeSrc;
in
{
  # Set once in the Host Profile (`my.thunar.enable`, declared by `system.nix`); this half follows it.
  options.my.thunar.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.thunar.enable;
    description = "Thunar declarative custom actions, bookmarks, and MIME association.";
  };

  config = lib.mkIf cfg.enable {
    xdg.mimeApps = {
      enable = true;
      defaultApplications = {
        "inode/directory" = [ "thunar.desktop" ];
      };
    };

    # Mouse-oriented + full-keyboard Thunar 4.20 UX via xfconf-query (leaves
    # window geometry and per-folder sort state writable by Thunar).
    xfconf.settings.thunar = {
      # Keep menubar tucked behind the expandable toolbar menu button (Alt / F10 / Ctrl+M).
      "last-menubar-visible" = false;
      "last-statusbar-visible" = true;
      "last-location-bar" = "ThunarLocationButtons";
      "last-side-pane" = "ThunarShortcutsPane";
      # Wide enough so Documents, Downloads, File System, and Browse Network never truncate.
      "last-separator-position" = 244;
      # Visible mouse controls: navigation, clickable breadcrumbs, search, new tab,
      # split view (F3), expandable view switcher (Icons/Details/Compact), and hamburger menu.
      "last-toolbar-items" =
        "back:1,forward:1,open-parent:1,open-home:1,location-bar:1,search:1,new-tab:1,toggle-split-view:1,view-switcher:1,menu:1,reload:0,new-window:0,undo:0,redo:0,zoom-out:0,zoom-in:0,zoom-reset:0,view-as-icons:0,view-as-detailed-list:0,view-as-compact-list:0";
      "misc-symbolic-icons-in-toolbar" = true;
      "misc-symbolic-icons-in-sidepane" = true;
      "misc-small-toolbar-icons" = true;
      "shortcuts-icon-size" = "THUNAR_ICON_SIZE_16";
      # 48px icons: at 100% (64px) the coloured folders outweigh every other element of the Notch look.
      "last-icon-view-zoom-level" = "THUNAR_ZOOM_LEVEL_75_PERCENT";
      # Niri Window Box provides the window ring and band; disable redundant CSD titlebars.
      "misc-use-csd" = false;
      "misc-folders-first" = true;
      "misc-middle-click-in-tab" = true;
      "misc-tab-close-middle-click" = true;
      "misc-open-new-window-as-tab" = true;
      "misc-ctrl-scroll-wheel-to-zoom" = true;
      "misc-highlighting-enabled" = true;
      "misc-show-delete-action" = true;
      "misc-recursive-search" = "THUNAR_RECURSIVE_SEARCH_ALWAYS";
      "misc-image-preview-mode" = "THUNAR_IMAGE_PREVIEW_MODE_EMBEDDED";
      "misc-thumbnail-draw-frames" = false;
    };

    xdg.configFile = {
      # Notch UI Kit GTK3 stylesheet for Thunar (imported by ~/.config/gtk-3.0/gtk.css)
      "gtk-3.0/lomo/thunar.css".source = mkLink "objects/thunar/css/thunar.css" ../css/thunar.css;

      # Declarative Thunar Custom Actions (~/.config/Thunar/uca.xml)
      "Thunar/uca.xml".text = ''
        <?xml version="1.0" encoding="UTF-8"?>
        <actions>
          <action>
            <icon>utilities-terminal</icon>
            <name>Open Terminal Here</name>
            <submenu></submenu>
            <unique-id>lomo-open-terminal-here</unique-id>
            <command>${pkgs.ghostty}/bin/ghostty --working-directory=%f</command>
            <description>Open Ghostty in the selected directory</description>
            <range>*</range>
            <patterns>*</patterns>
            <directories/>
          </action>
          <action>
            <icon>accessories-text-editor</icon>
            <name>Open in Zed</name>
            <submenu></submenu>
            <unique-id>lomo-open-in-zed</unique-id>
            <command>zeditor %f</command>
            <description>Open file or directory in Zed editor</description>
            <range>*</range>
            <patterns>*</patterns>
            <directories/>
            <text-files/>
            <other-files/>
          </action>
          <action>
            <icon>edit-copy</icon>
            <name>Copy Path</name>
            <submenu></submenu>
            <unique-id>lomo-copy-path</unique-id>
            <command>${pkgs.bash}/bin/bash -c 'printf "%s" "$1" | ${pkgs.wl-clipboard}/bin/wl-copy' _ %f</command>
            <description>Copy the absolute path to the Wayland clipboard</description>
            <range>*</range>
            <patterns>*</patterns>
            <directories/>
            <audio-files/>
            <image-files/>
            <other-files/>
            <text-files/>
            <video-files/>
          </action>
          <action>
            <icon>preferences-desktop-wallpaper</icon>
            <name>Import as Lomo Palette</name>
            <submenu></submenu>
            <unique-id>lomo-import-palette</unique-id>
            <command>${pkgs.bash}/bin/bash -c 'name=$(basename "$1" | sed "s/\.[^.]*$//"); lomo-ctl theme import "$1" "$name" &amp;&amp; ${pkgs.libnotify}/bin/notify-send "Lomo Theme" "Imported palette: $name"' _ %f</command>
            <description>Generate a versioned dark/light Palette from this wallpaper image</description>
            <range>1</range>
            <patterns>*</patterns>
            <image-files/>
          </action>
        </actions>
      '';

      # Declarative GTK3 bookmarks shared by Thunar and xdg-desktop-portal-gtk
      "gtk-3.0/bookmarks".text = ''
        file://${homeDir}/Code Code
        file://${homeDir}/Documents Documents
        file://${homeDir}/Downloads Downloads
        file://${homeDir}/Pictures Pictures
      '';
    };

    xdg.desktopEntries.thunar = {
      name = "Files";
      genericName = "File Manager";
      comment = "Browse and manage files";
      exec = "thunar %U";
      icon = "lomo-app-files";
      terminal = false;
      categories = [ "System" "Core" "GTK" "FileTools" "FileManager" ];
      mimeType = [ "inode/directory" ];
      settings = {
        Keywords = "files;folders;browse;explorer;thunar;";
        StartupNotify = "true";
        StartupWMClass = "thunar";
      };
    };

    xdg.dataFile."applications/thunar.desktop".source =
      config.lib.file.mkOutOfStoreSymlink "/etc/profiles/per-user/${username}/share/applications/thunar.desktop";
  };
}
