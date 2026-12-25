// UI kit gallery: a standalone Quickshell window with three separate pages,
// each loaded only while it is shown:
//   Panels      a preview of the screen: sample wallpaper, frame and the REAL
//               Island on a mock daemon (UiKitPanels.qml). Pick the theme and
//               polarity in the Theme panel inside the preview, like on the desktop.
//   Components  every shared Notch* widget by category (UiKitComponents.qml).
//   Open issues proposals still waiting for a decision (UiKitProposals.qml).
// The window itself follows the system theme; the previews follow the sample
// theme and polarity chosen in the top bar (Components and Open issues).
// Everything shown is sample data: nothing is read from the system.
//
// Run:   quickshell -p ~/lomo/objects/UiKitGallery.qml
// Options: LOMO_GALLERY_PALETTE=ocean|ember|forest, LOMO_GALLERY_VIEW=panels|components|issues,
//          LOMO_GALLERY_POLARITY=light, LOMO_GALLERY_CATEGORY=foundations|controls|data,
//          LOMO_GALLERY_JUMP="Clock › Focus › Rules" (a Panels state),
//          LOMO_GALLERY_BARE=1 (only the screen preview, full window: README screenshots),
//          LOMO_GALLERY_SMOKE=1 (walk every page and state, print UIKIT-SMOKE-DONE, quit)
import QtQuick
import Quickshell
import Quickshell.Io
import "uigallery/qml"
import "uikit/qml"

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
        id: win
        visible: true
        title: "lomo UI kit"
        implicitWidth: 1280
        implicitHeight: 1000
        // Not the notch surface itself: the gallery window is a Niri window, framed by a ring and
        // band in that colour, which would vanish against it (black on black in dark).
        color: UiKitState.chrome.mixColors(UiKitState.chrome.bg, UiKitState.chrome.fg, 0.16)

        property int view: ({ panels: 0, components: 1, issues: 2 })[Quickshell.env("LOMO_GALLERY_VIEW")] || 0
        readonly property var pages: ["uigallery/qml/UiKitPanels.qml", "uigallery/qml/UiKitComponents.qml", "uigallery/qml/UiKitProposals.qml"]
        // Panels takes its theme from the Theme panel inside the preview.
        readonly property bool previewChoices: view !== 0

        // Top bar: the page choice in the middle, the small choices at the sides.
        Item {
            id: top
            x: 20
            y: 12
            width: parent.width - 40
            height: 34
            visible: !UiKitState.bare

            Row {
                id: leftChoices
                spacing: 8
                anchors.verticalCenter: parent.verticalCenter

                NotchIconButton {
                    theme: UiKitState.chrome
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "menu"
                    size: 28
                    toggled: UiKitState.sidebarOpen
                    visible: win.view !== 2
                    onClicked: UiKitState.sidebarOpen = !UiKitState.sidebarOpen
                }

                Row {
                    spacing: 6
                    visible: win.previewChoices
                    anchors.verticalCenter: parent.verticalCenter
                    NotchPill { theme: UiKitState.chrome; compact: true; icon: "moon"; label: "Dark"; active: !UiKitState.light; onClicked: UiKitState.light = false }
                    NotchPill { theme: UiKitState.chrome; compact: true; icon: "sun"; label: "Light"; active: UiKitState.light; onClicked: UiKitState.light = true }
                }
            }

            NotchSegmentedControl {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 400
                theme: UiKitState.chrome
                tabs: ["Panels", "Components", "Open issues"]
                currentIndex: win.view
                onTabSelected: i => win.view = i
            }

            Row {
                spacing: 6
                visible: win.previewChoices
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: UiKitState.themes
                    NotchPill {
                        required property var modelData
                        theme: UiKitState.chrome
                        compact: true
                        label: modelData.name
                        active: modelData.id === UiKitState.themeId
                        onClicked: UiKitState.themeId = modelData.id
                    }
                }
            }
        }

        // Only the shown page exists.
        Loader {
            anchors.fill: parent
            anchors.topMargin: UiKitState.bare ? 0 : 56
            source: win.pages[win.view]
        }
    }

    // ---- gallery-smoke: pages, categories, then every Panels state ----
    Timer {
        id: smokeStep
        interval: 700
        running: root.smoke
        repeat: true
        property int step: 0
        onTriggered: {
            // 0: Panels (its own timer walks the jumps), 1-3: component categories, 4: issues.
            if (step === 0) {
                if (!UiKitState.panelsDone) return;
                win.view = 1;
                UiKitState.category = 0;
            } else if (step <= 2) {
                UiKitState.category = step;
            } else if (step === 3) {
                win.view = 2;
            } else {
                console.log("UIKIT-SMOKE-DONE");
                Qt.quit();
            }
            step += 1;
        }
    }
}
