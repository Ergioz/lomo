// Specimen of the scrollbar entry: the real component `UiScrollbar` on two real `UiListRow` panels, side by side — at rest (completely clean edge) and while hovering or scrolling (4px overlay thumb visible).
import QtQuick
import "../../../uikit/qml/ui"

Row {
    id: spec

    property var theme
    property string ground: "softCard"

    spacing: 12

    component Panel: Rectangle {
        property bool activeBar: false
        property string caption: ""
        width: 220
        height: col.height + 12 + cap.height + 6
        radius: 16
        color: spec.theme.softCard

        Column {
            id: col
            x: 6
            y: 6
            width: parent.width - 12
            spacing: 0
            UiListRow { width: col.width; theme: spec.theme; icon: "wifi"; title: "Wi-Fi" }
            UiListRow { width: col.width; theme: spec.theme; icon: "bluetooth"; title: "Bluetooth" }
            UiListRow { width: col.width; theme: spec.theme; icon: "dark_mode"; title: "Night light" }
            UiListRow { width: col.width; theme: spec.theme; icon: "volume_up"; title: "Sound" }
        }
        UiScrollbar {
            theme: spec.theme
            anchors.right: parent.right
            anchors.rightMargin: 2
            y: 6
            height: col.height
            position: 0.12
            pageSize: 0.45
            active: parent.activeBar
        }
        Text {
            id: cap
            x: 12
            y: col.y + col.height + 4
            text: parent.caption
            color: spec.theme.fgMuted
            font.family: spec.theme.uiFontFamily
            font.pixelSize: 10
        }
    }

    Panel { activeBar: false; caption: "At rest (hidden)" }
    Panel { activeBar: true; caption: "Hover / scrolling (4px)" }
}
