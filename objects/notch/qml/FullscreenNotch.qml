// The notch of a fullscreen window. Niri draws a fullscreen window over every Top-layer
// surface, so the notch lives on the Overlay layer and this object tucks it away (a slide up,
// `islandInset`) while a window is fullscreen on its output, and brings it back when asked.
// In its place a small notch-shaped pill hangs from the top edge of every output that has a
// fullscreen window: it slides out when the pointer touches the edge and away when the pointer
// leaves.
//
//   exit fullscreen | close | the real notch (only on the notch's own output)
//
// The third button brings the real notch down (`notchUp`) as the pill slides up. The notch
// goes back up 1.5 s after no panel is open and the pointer is away from it, or as soon as the
// window is no longer fullscreen. A window counts as fullscreen when it is the active one of an
// active workspace (not the keyboard-focused one: a notch panel takes the keyboard focus, and
// the window must stay fullscreen then) and its tile covers the output (Niri's IPC has no flag
// for it).
import QtQuick
import Quickshell
import Quickshell.Wayland

Item {
    id: fsn

    required property var theme
    property var windows: []
    property var workspaces: []
    // The output the real notch lives on, its height, and what the owner knows about it.
    property var notchScreen: null
    property real notchHeight: 38
    property bool panelOpen: false
    property bool notchHovered: false
    // The notch's gap under the screen frame when no window is fullscreen.
    property real frameThickness: 4

    // The real notch has been brought down over the fullscreen window.
    property bool notchUp: false

    // One NDJSON command line for the daemon (fullscreen toggle, close).
    signal command(string line)

    // The fullscreen window on this output's active workspace, or null.
    function fullscreenOn(screen) {
        if (!screen) return null;
        const ws = workspaces.find(s => s.active && s.output === screen.name);
        if (!ws) return null;
        const w = windows.find(x => x.id === ws.activeWindowId && x.workspaceId === ws.id);
        if (!w) return null;
        let tw = 0, th = 0;
        if (w.floating && w.layout) { tw = w.layout.w + 2 * w.layout.ring; th = w.layout.h + 2 * w.layout.ring; }
        else if (w.tile) { tw = w.tile.w; th = w.tile.h; }
        return tw >= screen.width - 1 && th >= screen.height - 1 ? w : null;
    }

    function send(type, id) {
        command(JSON.stringify({ type: type, id: id }) + "\n");
    }

    // ---- The real notch: tucked away, or down ----
    readonly property bool notchScreenFullscreen: fullscreenOn(notchScreen) !== null
    readonly property bool tucked: notchScreenFullscreen && !notchUp && !panelOpen
    // Where the notch sits: its normal gap under the screen frame, none while it is brought
    // down over a fullscreen window (the frame is not there), or up out of the screen while
    // a fullscreen window is up and the notch has not been asked for.
    property real islandInset: tucked ? -(notchHeight + 16) : (notchScreenFullscreen ? 0 : frameThickness)
    // Down fast and settling (overlapping the pill leaving), up with an even ease.
    Behavior on islandInset {
        NumberAnimation { duration: 300; easing.type: fsn.tucked ? Easing.InOutCubic : Easing.OutCubic }
    }

    onNotchScreenFullscreenChanged: if (!notchScreenFullscreen) notchUp = false
    // A panel opened by a key over a fullscreen window must be seen, and it takes the keyboard.
    onPanelOpenChanged: if (panelOpen && notchScreenFullscreen) notchUp = true

    // A pointer that has not moved since the notch came down reports no hover, so the notch
    // gets a longer grace until the pointer has been over it once.
    readonly property int graceMs: 4000
    readonly property int leaveMs: 1500
    property bool notchEntered: false
    onNotchUpChanged: notchEntered = false
    onNotchHoveredChanged: if (notchHovered && notchUp) notchEntered = true
    readonly property bool notchIdle: notchUp && !panelOpen && !notchHovered
    onNotchIdleChanged: if (notchIdle) awayTimer.restart(); else awayTimer.stop()
    Timer { id: awayTimer; interval: fsn.notchEntered ? fsn.leaveMs : fsn.graceMs; onTriggered: fsn.notchUp = false }

    // ---- The pill ----
    readonly property real stripWidth: 320
    // The pill is a notch surface (38 high) and the window leaves a little room under it.
    readonly property real surfaceHeight: 46

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: win

            required property var modelData
            screen: modelData

            readonly property var fsWin: fsn.fullscreenOn(modelData)
            readonly property bool isNotchScreen: !!fsn.notchScreen && modelData.name === fsn.notchScreen.name
            // On the notch's own output the real notch comes down in its place while it is up:
            // the pill slides away (it stays mapped for that) as the notch slides in.
            readonly property bool notchHere: isNotchScreen && fsn.notchUp
            onNotchHereChanged: if (notchHere) { open = false; closeTimer.stop(); }
            visible: fsWin !== null

            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: fsn.surfaceHeight
            exclusiveZone: -1
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "lomo-shell-fullscreen-notch"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            color: "transparent"

            // Only the edge strip and, while it is out, the pill take the pointer; the rest of
            // the surface lets everything through to the window.
            mask: Region {
                item: strip
                regions: [Region { item: pillHit }]
            }

            property bool open: false
            readonly property bool pointerIn: stripHover.hovered || pillHover.hovered
            onPointerInChanged: {
                if (pointerIn && !notchHere) { open = true; closeTimer.stop(); }
                else closeTimer.restart();
            }
            // A new fullscreen window starts with the pill away.
            onFsWinChanged: if (!fsWin) { open = false; closeTimer.stop(); }
            Timer { id: closeTimer; interval: 700; onTriggered: win.open = false }

            Item {
                id: strip
                x: (win.width - width) / 2
                y: 0
                width: fsn.stripWidth
                height: win.notchHere ? 0 : 4
                HoverHandler { id: stripHover }
                // The hint that there is something up here.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 64
                    height: 3
                    radius: 1.5
                    color: fsn.theme.fg
                    opacity: (win.open || win.notchHere) ? 0 : 0.4
                    Behavior on opacity { NumberAnimation { duration: 160 } }
                }
            }

            // The pill's hit area: its size while out, nothing while away.
            Item {
                id: pillHit
                x: (win.width - pill.width) / 2
                y: 0
                width: win.open ? pill.width : 0
                height: win.open ? pill.height : 0
                HoverHandler { id: pillHover }
            }

            // It comes out of the top edge: an item at the edge clips it, so it is never seen
            // apart from the edge, and the motion has no overshoot (that would open a gap).
            Item {
                x: (win.width - pill.width) / 2
                y: 0
                width: pill.width
                height: pill.height
                clip: true

                NotchHang {
                    id: pill
                    theme: fsn.theme
                    y: win.open ? 0 : -height
                    Behavior on y {
                        NumberAnimation {
                            duration: win.open ? 260 : 200
                            easing.type: win.open ? Easing.OutCubic : Easing.InCubic
                        }
                    }

                    NotchStripSlot {
                        theme: fsn.theme
                        kind: "exit"
                        onClicked: if (win.fsWin) fsn.send("fullscreenWindow", win.fsWin.id)
                    }
                    NotchStripSlot {
                        theme: fsn.theme
                        kind: "close"
                        tone: fsn.theme.accent
                        onClicked: if (win.fsWin) fsn.send("closeWindow", win.fsWin.id)
                    }
                    NotchStripSlot {
                        // The real notch only exists on one output.
                        visible: win.isNotchScreen
                        theme: fsn.theme
                        kind: "expand"
                        onClicked: fsn.notchUp = true
                    }
                }
            }
        }
    }
}
