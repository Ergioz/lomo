// Desktop-entry lookup, title cleanup, and Material Symbols glyph mapping for
// focused-window focus notices in the notch.
import QtQuick
import Quickshell

QtObject {
    function classify(key) {
        const k = (key || "").toLowerCase();
        if (/(ghostty|kitty|alacritty|foot|wezterm|konsole|term|st$|urxvt)/.test(k)) return "terminal";
        if (/(librewolf|firefox|chromium|chrome|brave|zen|vivaldi|qutebrowser|epiphany|browser)/.test(k)) return "browser";
        if (/(zed|code|vscode|vscodium|neovim|nvim|vim|cursor|antigravity|jetbrains|idea|clion|rustrover|sublime|emacs|editor)/.test(k)) return "editor";
        if (/(obsidian|logseq|notion|joplin|notes|writer)/.test(k)) return "notes";
        if (/(spotify|spotube|ncspot|rhythmbox|audacious|amberol|lollypop|music)/.test(k)) return "music";
        if (/(mpv|vlc|celluloid|totem|kodi|obs)/.test(k)) return "video";
        if (/(nautilus|dolphin|thunar|pcmanfm|yazi|nemo|files|ranger)/.test(k)) return "files";
        if (/(discord|vesktop|telegram|signal|slack|element|matrix|whatsapp)/.test(k)) return "chat";
        if (/(thunderbird|geary|mail|mutt)/.test(k)) return "mail";
        if (/(steam|lutris|heroic|prism|minecraft|retroarch|gamescope)/.test(k)) return "game";
        if (/(gimp|inkscape|blender|krita|imv|loupe|swappy|darktable|rawtherapee|image|photo)/.test(k)) return "image";
        if (/(zathura|evince|okular|sioyek|libreoffice|calibre|foliate)/.test(k)) return "docs";
        if (/(pavucontrol|blueman|nm-connection|btop|htop|settings|control)/.test(k)) return "settings";
        return "default";
    }

    readonly property var materialGlyphMap: ({
        terminal: "terminal",
        browser: "public",
        editor: "code",
        notes: "edit_note",
        music: "music_note",
        video: "play_circle",
        files: "folder",
        chat: "chat_bubble",
        mail: "mail",
        game: "sports_esports",
        image: "image",
        docs: "menu_book",
        settings: "tune",
        "default": "web_asset"
    })

    readonly property var notchGlyphMap: ({
        terminal: "terminal",
        browser: "globe",
        editor: "edit",
        notes: "paper",
        music: "music_note",
        video: "play_arrow",
        files: "folder",
        chat: "notifications",
        mail: "paper",
        game: "grid",
        image: "image",
        docs: "paper",
        settings: "settings",
        "default": "grid"
    })

    function resolveGlyph(key) {
        return materialGlyphMap[classify(key)] || "web_asset";
    }

    // The same grouping as `resolveGlyph`, as names the shared `NotchGlyph`
    // can draw (the Launcher tab's app covers and window cards).
    function notchGlyph(key) {
        return notchGlyphMap[classify(key)] || "grid";
    }

    function resolve(appId, rawTitle) {
        const id = (appId || "").trim();
        let entryName = "";
        if (id !== "") {
            try {
                const entry = DesktopEntries.heuristicLookup(id);
                if (entry && entry.name) entryName = entry.name;
            } catch (e) {}
        }

        // Friendly app name: prefer desktop entry name, else derive from appId.
        let appName = entryName;
        if (!appName && id) {
            const tail = id.split(".").pop().replace(/[-_]+/g, " ").trim();
            appName = tail ? (tail.charAt(0).toUpperCase() + tail.slice(1)) : id;
        }

        // Clean window title: collapse whitespace and strip redundant trailing
        // " — AppName" / " - AppName" suffixes when they repeat the app name.
        let cleanTitle = (rawTitle || "").replace(/\s+/g, " ").trim();
        if (cleanTitle && appName) {
            const escaped = appName.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
            const suffixRe = new RegExp("\\s*[\\-—–|·]\\s*" + escaped + "(?:\\s+v?\\d[\\w.-]*)?$", "i");
            const stripped = cleanTitle.replace(suffixRe, "").trim();
            if (stripped.length > 0) cleanTitle = stripped;
            if (cleanTitle.toLowerCase() === appName.toLowerCase()) cleanTitle = "";
        }

        return {
            glyph: resolveGlyph(id + " " + appName),
            appName: appName.toUpperCase(),
            title: cleanTitle
        };
    }
}
