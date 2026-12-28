# Declarative LibreWolf Home Manager Feature Module (`objects/librewolf/nix/module.nix`).
#
# The browser itself, its extensions, policies and non-visual prefs, plus the hot-reload engine for its styling:
# the AutoConfig script `js/lomo-chrome.cfg` (baked into the package) watches `chrome/userChrome.css` and
# `chrome/userContent.css` in the profile and repaints every open window when they change. The browser reads a
# flat `chrome/` by file name, so the files of the object's parts (`css/`, `js/`, `data/`) are linked one by one
# into `~/.librewolf/default/chrome/` (Live Links into the checkout with `my.session.liveReload`, so an edit
# applies at once without a rebuild); a file name used in two parts fails the build. The restyle itself is
# built level by level (`.scratch/librewolf/`). Also deploys the `lomo-fox` shim.
{ config, lib, pkgs, osConfig, ... }:

let
  cfg = config.my.librewolf;
  uiCfg = config.my.session;
  objectDir = ../.;
  # Files of those parts that the browser does not read from `chrome/`: the AutoConfig script is baked into the
  # package, the checks belong to the sandbox loop.
  notChrome = [ "lomo-chrome.cfg" "chrome-checks.json" ];
  chromeParts = [ "css" "js" "data" ];
  partFiles = part:
    map (name: { inherit part name; })
      (lib.filter (n: !(lib.elem n notChrome)) (builtins.attrNames (builtins.readDir (objectDir + "/${part}"))));
  chromeEntries = lib.concatMap partFiles chromeParts;
  chromeNames = map (e: e.name) chromeEntries;
  mkLink = { part, name }:
    if uiCfg.liveReload
    then config.lib.file.mkOutOfStoreSymlink "${uiCfg.repoPath}/objects/librewolf/${part}/${name}"
    else objectDir + "/${part}/${name}";
in
assert lib.assertMsg (lib.length chromeNames == lib.length (lib.unique chromeNames))
  "librewolf: a file name is used in two of the parts ${toString chromeParts}; the browser reads one flat chrome/";

{
  # Set once in the Host Profile (`my.librewolf.enable`, declared by `system.nix`); this half follows it.
  options.my.librewolf.enable = lib.mkOption {
    type = lib.types.bool;
    default = osConfig.my.librewolf.enable;
    description = "Declarative LibreWolf browser with its extensions, kit stylesheets and hot reload.";
  };

  config = lib.mkIf cfg.enable {
    programs.librewolf = {
      enable = true;

      package = pkgs.librewolf.override {
        extraAutoConfig = ''
          pref("general.config.sandbox_enabled", false);
        '';
        extraPrefsFiles = [
          (pkgs.writeText "librewolf-lomo-chrome.cfg" (builtins.readFile ../js/lomo-chrome.cfg))
        ];
      };

      policies = {
        # One search engine and no choice. LibreWolf's DuckDuckGo is the No-AI one (`noai.duckduckgo.com`); the names are
        # those of its search configuration.
        SearchEngines = {
          Default = "DuckDuckGo No-AI";
          Remove = [ "Startpage" "Mojeek" "Wikipedia (en)" ];
          PreventInstalls = true;
        };
        ExtensionSettings = {
          "uBlock0@raymondhill.net" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
            installation_mode = "normal_installed";
          };
          "addon@darkreader.org" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/darkreader/latest.xpi";
            installation_mode = "normal_installed";
          };
          "litetube-v1-release@my-addon.com" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/litetube-adfree/latest.xpi";
            installation_mode = "normal_installed";
          };
          "{60B7679C-BED9-11E5-998D-8526BB8E7F8B}" = {
            install_url = "https://addons.mozilla.org/firefox/downloads/latest/popup-blocker-ultimate/latest.xpi";
            installation_mode = "normal_installed";
          };
        };
      };

      profiles.default = {
        id = 0;
        name = "default";
        isDefault = true;
        path = "default";

        settings = {
          "browser.startup.page" = 1;
          "browser.startup.homepage" = "about:newtab";
          "browser.newtabpage.enabled" = true;
          "browser.newtabpage.activity-stream.showSearch" = false; # the address bar is the one search field
          "browser.aboutwelcome.enabled" = false;
          "browser.startup.homepage_override.mstone" = "ignore";
          "extensions.autoDisableScopes" = 0;
          "extensions.enabledScopes" = 15;
          "extensions.startupScanScopes" = 15;
          "font.name.monospace.x-unicode" = "Google Sans Code";
          "font.name.monospace.x-western" = "Google Sans Code";
          "font.name.sans-serif.x-western" = "Google Sans Flex";
          "browser.toolbars.bookmarks.visibility" = "newtab";
          "browser.fullscreen.autohide" = false;
          "browser.download.autohideButton" = false;
          # Layout the profile already had by hand, declared: vertical tabs in the sidebar on the right.
          "browser.uidensity" = 2;
          "sidebar.verticalTabs" = true;
          "sidebar.visibility" = "always-show"; # a narrow icon rail that opens and closes only on a click (the rail's expander button)
          "sidebar.position_start" = false;
          "sidebar.verticalTabs.dragToPinPromo.dismissed" = true;
        };
      };
    };

    # The stylesheets, file by file: the directory itself stays a real one (generated files are written into it).
    home.file = lib.listToAttrs (map
      (e: lib.nameValuePair ".librewolf/default/chrome/${e.name}" { source = mkLink e; })
      chromeEntries) // {
      # Drives a throwaway headless LibreWolf (DOM, styles, screenshots, checks); its engine `py/lomo-fox.py` runs from the checkout
      ".local/bin/lomo-fox" = {
        source = ../sh/lomo-fox;
        executable = true;
      };
    };
  };
}
