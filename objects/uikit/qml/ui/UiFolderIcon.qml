// The decided folder icon for icon views (entry `file-folder-icons`) as a real component: 48x48 `softAccent` rounded tile (`radius: 12`) holding an outlined `24px` `UiIcon` in `accent`; hidden folders dim to `0.5` opacity.
import QtQuick

Item {
    id: root

    required property var theme
    property string icon: "folder"
    property int size: 48
    property int glyphSize: Math.round(size / 2)
    property bool hidden: false

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size
    opacity: hidden ? 0.5 : 1.0

    Rectangle {
        anchors.fill: parent
        radius: Math.round(root.size / 4)
        color: root.theme.softAccent

        UiIcon {
            anchors.centerIn: parent
            theme: root.theme
            name: root.icon
            size: root.glyphSize
            color: root.theme.accent
        }
    }
}
