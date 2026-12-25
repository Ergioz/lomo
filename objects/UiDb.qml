// UI database: a light standalone Quickshell window with two tabs, Components (one block per element: the element, its description and the rules it follows and imposes)
// and Prototypes (the open questions as real candidates, plus the queue of elements still to style). It starts empty and grows one element at a time.
// The window follows the system theme; the specimens follow the sample theme and polarity chosen in the top bar. Everything shown is sample data.
//
// Run:     quickshell -p ~/lomo/objects/UiDb.qml     (or `lomo uidb window open`)
// Options: LOMO_UIDB_TAB=components|prototypes, LOMO_UIDB_POLARITY=light, LOMO_UIDB_PALETTE=ocean|ember|forest, LOMO_UIDB_JUMP=<entry id>
import QtQuick
import Quickshell
import Quickshell.Io
import "uidb/qml"
import "uikit/qml/ui"
import "uikit/qml"

ShellRoot {
    id: root

    // Nothing in the database may act on the system.
    Binding { target: RuntimeMode; property: "preview"; value: true }

    Connections {
        target: Quickshell
        function onReloadCompleted() { Quickshell.inhibitReloadPopup(); }
        function onReloadFailed(errorString) { Quickshell.inhibitReloadPopup(); }
    }

    // Logs UIDB-READY once every specimen on screen has finished loading (loaded or failed): `lomo uidb window` waits for the line, so a check or a capture never runs on a half-loaded window.
    Timer {
        property int ticks: 0
        property int stable: 0
        interval: 400
        running: true
        repeat: true
        onTriggered: {
            ticks++;
            if (ticks >= 5 && UiDbState.specDone >= UiDbState.specTotal) stable++; else stable = 0;
            if (stable >= 2) {
                console.log("UIDB-READY total=" + UiDbState.specTotal + " failed=" + UiDbState.specFailed);
                // `LOMO_UIDB_GRAB=<png>` (offscreen rendering, `lomo uidb window render`): save the window content to a file and quit.
                const out = Quickshell.env("LOMO_UIDB_GRAB");
                if (out) content.grabToImage(r => { r.saveToFile(out); console.log("UIDB-GRABBED " + out); Qt.quit(); });
                running = false;
            }
        }
    }

    // The window chrome follows the desktop's Active Theme file.
    FileView {
        id: systemFile
        path: Quickshell.env("LOMO_THEME_FILE") || ((Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/theme/current.json")
        watchChanges: true
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: sys
            property string name: ""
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
        target: UiDbState
        property: "systemSrc"
        value: ({ name: sys.name, mode: sys.mode, bg: sys.bg, surface: sys.surface, surfaceHigh: sys.surfaceHigh, fg: sys.fg, fgMuted: sys.fgMuted,
            accent: sys.accent, accentFg: sys.accentFg, secondary: sys.secondary, secondaryFg: sys.secondaryFg, border: sys.border,
            borderMuted: sys.borderMuted, error: sys.error, errorFg: sys.errorFg })
    }

    FloatingWindow {
        id: win
        visible: true
        title: "lomo UI database"
        implicitWidth: Number(Quickshell.env("LOMO_UIDB_W")) || 1000
        implicitHeight: Number(Quickshell.env("LOMO_UIDB_H")) || 900
        // One tone off the notch surface, like the window body of the other themed apps: the Niri ring and band stay visible around it.
        color: UiDbState.chrome.mixColors(UiDbState.chrome.bg, UiDbState.chrome.fg, 0.16)

        // The content as one item, over the window's own tone, so that the offscreen render can grab it (`LOMO_UIDB_GRAB`).
        Item {
            id: content
            anchors.fill: parent
            Rectangle { anchors.fill: parent; color: win.color }

            Item {
                x: 24
                y: 12
                width: parent.width - 48
                height: 42

                // The polarity and the sample themes are choices among a few: the decided segmented control (`uidb/qml/ui/UiSegmented.qml`). Measures is a toggle: a small button with its state in words, until the switch is decided.
                Row {
                    spacing: 6
                    anchors.verticalCenter: parent.verticalCenter
                    UiSegmented {
                        anchors.verticalCenter: parent.verticalCenter
                        theme: UiDbState.chrome
                        items: ["Dark", "Light"]
                        currentIndex: UiDbState.light ? 1 : 0
                        onItemSelected: i => UiDbState.light = (i === 1)
                    }
                    // A toggle until the switch is decided: the decided small button (26, clickable), its state said in words.
                    UiButton { anchors.verticalCenter: parent.verticalCenter; theme: UiDbState.chrome; text: UiDbState.measures ? "Measures on" : "Measures off"; visible: UiDbState.tab === 1; onClicked: UiDbState.measures = !UiDbState.measures }
                }

                // The view switch is a decided component: the fixed tabs of the `tab` entry (`uidb/qml/ui/UiTabStrip.qml`), in a block of radius 16 and inset 8.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    width: viewTabs.width + 16
                    height: viewTabs.height + 16
                    radius: 16
                    color: UiDbState.chrome.softCard
                    UiTabStrip {
                        id: viewTabs
                        x: 8
                        y: 8
                        theme: UiDbState.chrome
                        tabs: ["Components", "Prototypes"]
                        currentIndex: UiDbState.tab
                        onTabSelected: i => UiDbState.tab = i
                    }
                }

                UiSegmented {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    theme: UiDbState.chrome
                    items: UiDbState.themes.map(t => t.name)
                    currentIndex: Math.max(0, UiDbState.themes.findIndex(t => t.id === UiDbState.themeId))
                    onItemSelected: i => UiDbState.themeId = UiDbState.themes[i].id
                }
            }

            // Only the shown tab exists.
            Loader {
                anchors.fill: parent
                anchors.topMargin: 12 + 42 + 12
                source: UiDbState.tab === 0 ? "uidb/qml/UiDbComponents.qml" : "uidb/qml/UiDbPrototypes.qml"
            }
        }
    }
}
