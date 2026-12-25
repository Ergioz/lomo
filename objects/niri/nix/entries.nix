# Home Manager module of the `niri` object: the role-based desktop entries of the core apps (imported by `module.nix`).
#
# Core desktop entries (`Terminal`, `Editor`, `Browser`, `Notes`, `Documents`, `Photos`)
# activated automatically when `my.niri.enable` is true. The entries of the optional apps
# (`Video`, `Music`, `VPN`) belong to the `tubehaus`, `spotube` and `nordvpn` objects.
{ config, lib, pkgs, username, ... }:

let
  niriEnabled = config.my.niri.enable;

  mirrorDesktop = id: {
    "applications/${id}.desktop".source =
      config.lib.file.mkOutOfStoreSymlink "/etc/profiles/per-user/${username}/share/applications/${id}.desktop";
  };

in
{
  config = lib.mkMerge [
    (lib.mkIf niriEnabled {
      xdg.dataFile = lib.mkMerge [
        (mirrorDesktop "com.mitchellh.ghostty")
        (mirrorDesktop "dev.zed.Zed")
        (mirrorDesktop "librewolf")
        (mirrorDesktop "obsidian")
        (mirrorDesktop "org.gnome.Loupe")
        (mirrorDesktop "org.gnome.Papers")
      ];

      xdg.desktopEntries = {
        "com.mitchellh.ghostty" = {
          name = "Terminal";
          genericName = "Terminal Emulator";
          comment = "Command-line terminal";
          exec = "${pkgs.ghostty}/bin/ghostty --gtk-single-instance=true";
          icon = "lomo-app-terminal";
          terminal = false;
          categories = [ "System" "TerminalEmulator" ];
          actions = {
            new-window = {
              name = "New Window";
              exec = "${pkgs.ghostty}/bin/ghostty --gtk-single-instance=true";
            };
          };
          settings = {
            TryExec = "${pkgs.ghostty}/bin/ghostty";
            Keywords = "terminal;shell;console;tty;pty;ghostty;";
            StartupNotify = "true";
            StartupWMClass = "com.mitchellh.ghostty";
            DBusActivatable = "true";
            X-TerminalArgExec = "-e";
            X-TerminalArgTitle = "--title=";
            X-TerminalArgAppId = "--class=";
            X-TerminalArgDir = "--working-directory=";
            X-TerminalArgHold = "--wait-after-command";
          };
        };

        "dev.zed.Zed" = {
          name = "Editor";
          genericName = "Code Editor";
          comment = "Edit code and text files";
          exec = "zeditor %U";
          icon = "lomo-app-editor";
          terminal = false;
          categories = [ "Utility" "TextEditor" "Development" "IDE" ];
          mimeType = [ "text/plain" "application/x-zerosize" "x-scheme-handler/zed" ];
          actions = {
            NewWorkspace = {
              name = "Open a new workspace";
              exec = "zeditor --new %U";
            };
          };
          settings = {
            TryExec = "zeditor";
            Keywords = "editor;code;text;ide;programming;zed;";
            StartupNotify = "true";
            StartupWMClass = "dev.zed.Zed";
          };
        };

        librewolf = {
          name = "Browser";
          genericName = "Web Browser";
          comment = "Browse the web";
          exec = "librewolf --name librewolf %U";
          icon = "lomo-app-browser";
          terminal = false;
          categories = [ "Network" "WebBrowser" ];
          mimeType = [
            "text/html"
            "text/xml"
            "application/xhtml+xml"
            "application/vnd.mozilla.xul+xml"
            "x-scheme-handler/http"
            "x-scheme-handler/https"
          ];
          actions = {
            new-private-window = {
              name = "New Private Window";
              exec = "librewolf --private-window %U";
            };
            new-window = {
              name = "New Window";
              exec = "librewolf --new-window %U";
            };
          };
          settings = {
            Keywords = "browser;web;internet;librewolf;firefox;";
            StartupNotify = "true";
            StartupWMClass = "librewolf";
          };
        };

        obsidian = {
          name = "Notes";
          genericName = "Note Taking";
          comment = "Write notes and manage knowledge base";
          exec = "obsidian %u";
          icon = "lomo-app-notes";
          terminal = false;
          categories = [ "Office" "Utility" ];
          mimeType = [ "x-scheme-handler/obsidian" ];
          settings = {
            Keywords = "notes;markdown;wiki;knowledge;obsidian;";
            StartupWMClass = "md.obsidian.Obsidian";
          };
        };

        "org.gnome.Loupe" = {
          name = "Photos";
          genericName = "Image Viewer";
          comment = "View images and photos";
          exec = "loupe %U";
          icon = "lomo-app-photos";
          terminal = false;
          categories = [ "GNOME" "GTK" "Graphics" "2DGraphics" "RasterGraphics" "Viewer" ];
          mimeType = [
            "image/avif"
            "image/bmp"
            "image/gif"
            "image/heic"
            "image/heif"
            "image/jpeg"
            "image/jxl"
            "image/png"
            "image/qoi"
            "image/svg+xml"
            "image/svg+xml-compressed"
            "image/tiff"
            "image/vnd.microsoft.icon"
            "image/webp"
            "image/x-dds"
            "image/x-exr"
            "image/x-ico"
            "image/x-portable-anymap"
            "image/x-portable-bitmap"
            "image/x-portable-graymap"
            "image/x-portable-pixmap"
            "image/x-tga"
          ];
          actions = {
            new-window = {
              name = "New Window";
              exec = "loupe --new-window";
            };
          };
          settings = {
            TryExec = "loupe";
            Keywords = "image;images;photo;photos;picture;pictures;viewer;gallery;loupe;";
            StartupNotify = "true";
            StartupWMClass = "org.gnome.Loupe";
          };
        };

        "org.gnome.Papers" = {
          name = "Documents";
          genericName = "Document Viewer";
          comment = "View PDF and multi-page documents";
          exec = "papers %U";
          icon = "lomo-app-documents";
          terminal = false;
          categories = [ "GNOME" "GTK" "Office" "Viewer" ];
          mimeType = [ "application/pdf" "image/vnd.djvu" "image/tiff" ];
          actions = {
            new-window = {
              name = "New Window";
              exec = "papers";
            };
          };
          settings = {
            TryExec = "papers";
            Keywords = "pdf;djvu;tiff;document;documents;viewer;papers;";
            StartupNotify = "true";
          };
        };
      };
    })
  ];
}
