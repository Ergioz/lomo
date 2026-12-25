// Specimen of the hint-footer entry: the real component `UiHintFooter` inside a notch `softCard` (collapsed and expanded).
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 292
    implicitHeight: col.implicitHeight + 12

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Column {
            id: col
            x: 6
            y: 6
            width: parent.width - 12
            spacing: 12

            UiHintFooter {
                width: parent.width
                theme: root.theme
                expanded: false
                rows: [
                    [{ key: "Enter", label: "Focus" }, { key: "Esc", label: "Close" }]
                ]
            }

            UiHintFooter {
                width: parent.width
                theme: root.theme
                expanded: true
                rows: [
                    [{ key: "Enter", label: "Focus" }, { key: "Esc", label: "Close" }],
                    [{ key: "Tab", label: "Window" }, { key: "Ctrl+G", label: "View" }]
                ]
            }
        }
    }
}
