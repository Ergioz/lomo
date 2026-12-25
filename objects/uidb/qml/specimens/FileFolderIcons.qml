// Specimen of the file-folder-icons entry: the real component `UiFolderIcon` inside a `softCard` grid (normal, special, and hidden).
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 296
    implicitHeight: row.implicitHeight + 24

    readonly property var items: [
        { name: "Documents", icon: "folder",      hidden: false },
        { name: "Pictures",  icon: "folder_open", hidden: false },
        { name: ".config",   icon: "folder",      hidden: true  }
    ]

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 24

            Repeater {
                model: root.items
                delegate: Column {
                    required property var modelData
                    spacing: 6

                    UiFolderIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        theme: root.theme
                        icon: modelData.icon
                        hidden: modelData.hidden
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        opacity: modelData.hidden ? 0.5 : 1.0
                        text: modelData.name
                        color: modelData.hidden ? root.theme.fgMuted : root.theme.fg
                        font.family: root.theme.uiFontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }
            }
        }
    }
}
