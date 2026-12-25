// Specimen of the icon-bar entry: the real component `UiIconBar` inside a notch `softCard` (transport bar with toggled, focused, highlighted, and unavailable actions).
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 276
    implicitHeight: 50

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        UiIconBar {
            anchors.centerIn: parent
            theme: root.theme
            focusedIndex: 1
            items: [
                { icon: "shuffle",       toggled: true },
                { icon: "skip_previous" },
                { icon: "pause",         highlight: true },
                { icon: "skip_next" },
                { icon: "repeat",        available: false }
            ]
        }
    }
}
