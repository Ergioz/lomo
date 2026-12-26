// The panel test bench (still named "gallery"): a preview of the screen with a sample wallpaper, the frame and the REAL
// Island on a mock daemon (UiKitPanels.qml), and a side menu that jumps to every panel state. Used by the gate's smoke
// walk, by `lomo-gallery shot` (headless) and by `lomo-showcase`. Pick the theme and polarity in the Theme panel inside
// the preview. Everything shown is sample data: nothing is read from the system.
//
// Run:   lomo-gallery open
// Options: LOMO_GALLERY_PALETTE=ocean|ember|forest, LOMO_GALLERY_POLARITY=light,
//          LOMO_GALLERY_JUMP="Clock › Focus › Rules" (a Panels state),
//          LOMO_GALLERY_BARE=1 (only the screen preview, full window: README screenshots),
//          LOMO_GALLERY_SMOKE=1 (walk every state, print UIKIT-SMOKE-DONE, quit)
import QtQuick
import Quickshell
import Quickshell.Io
import "uigallery/qml"
import "uikit/qml"
import "uikit/qml/ui"

ShellRoot {
    id: root

    readonly property bool smoke: UiKitState.smoke

    // Nothing in the gallery may act on the system (Wi-Fi, audio, services).
    Binding { target: RuntimeMode; property: "preview"; value: true }

    // The gallery reloads itself on every edit; keep Quickshell's own popup off the desktop.
    Connections {
        target: Quickshell
        function onReloadCompleted() { Quickshell.inhibitReloadPopup(); }
        function onReloadFailed(errorString) { Quickshell.inhibitReloadPopup(); }
    }

    // The SYSTEM theme (the desktop's Active Theme file) drives the gallery's own
    // chrome; the sample themes only drive what the gallery previews.
    FileView {
        id: systemFile
        path: Quickshell.env("LOMO_THEME_FILE") || ((Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/theme/current.json")
        watchChanges: true
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: sys
            property string name: ""
            property string paletteId: ""
            property string mode: "dark"
            property string bg: "#0f1115"
            property string surface: "#161920"
            property string surfaceHigh: "#1e232d"
            property string fg: "#e6edf3"
            property string fgMuted: "#9aa4b2"
            property string accent: "#7aa2f7"
            property string accentFg: "#0f1115"
            property string secondary: "#bb9af7"
            property string secondaryFg: "#0f1115"
            property string border: "#2d3545"
            property string borderMuted: "#1f2532"
            property string error: "#f7768e"
            property string errorFg: "#0f1115"
        }
    }

    Binding {
        target: UiKitState
        property: "systemSrc"
        value: ({ name: sys.name, mode: sys.mode, bg: sys.bg, surface: sys.surface, surfaceHigh: sys.surfaceHigh, fg: sys.fg, fgMuted: sys.fgMuted,
            accent: sys.accent, accentFg: sys.accentFg, secondary: sys.secondary, secondaryFg: sys.secondaryFg, border: sys.border,
            borderMuted: sys.borderMuted, error: sys.error, errorFg: sys.errorFg })
    }

    FloatingWindow {
        visible: true
        title: "lomo UI kit"
        implicitWidth: 1280
        implicitHeight: 1000
        // Not the notch surface itself: the gallery window is a Niri window, framed by a ring and
        // band in that colour, which would vanish against it (black on black in dark).
        color: UiKitState.chrome.mixColors(UiKitState.chrome.bg, UiKitState.chrome.fg, 0.16)

        // Shows and hides the side menu.
        UiIconButton {
            dense: false
            id: menuButton
            x: 20
            y: 12
            visible: !UiKitState.bare
            theme: UiKitState.chrome
            icon: "menu"
            on: UiKitState.sidebarOpen
            onClicked: UiKitState.sidebarOpen = !UiKitState.sidebarOpen
        }

        Loader {
            anchors.fill: parent
            anchors.topMargin: UiKitState.bare ? 0 : 56
            source: "uigallery/qml/UiKitPanels.qml"
        }
    }

    // ---- gallery-smoke: quit once the Panels page has walked every state ----
    Timer {
        interval: 700
        running: root.smoke
        repeat: true
        onTriggered: {
            if (!UiKitState.panelsDone) return;
            console.log("UIKIT-SMOKE-DONE");
            Qt.quit();
        }
    }
}
