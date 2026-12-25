// Perimeter AMOLED screen frame (#000000) seamlessly connected to the top
// notch. Renders a subtle thin bezel around all four screen edges with
// concave inner corners matching the notch's ear curvature. Completely
// click-through (`mask: Region {}`) and fades out in Niri Overview alongside
// the notch. The artwork itself is `ScreenFrameArt.qml` (shared with the UI
// kit gallery's desktop preview).
import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: frame

    property real thickness: 4
    property real cornerRadius: 22
    property color frameColor: "#000000"
    property bool overviewOpen: false

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusiveZone: -1
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "lomo-shell-frame"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"

    // Empty input mask: all pointer events pass straight through to windows
    // and the notch.
    mask: Region {}

    ScreenFrameArt {
        anchors.fill: parent
        thickness: frame.thickness
        cornerRadius: frame.cornerRadius
        frameColor: frame.frameColor
        overviewOpen: frame.overviewOpen
    }
}
