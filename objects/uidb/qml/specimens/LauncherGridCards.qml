// Specimen of the launcher-grid-card entry: the real component `UiLauncherCard` in a 2-column notch `bg` grid.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "bg"

    implicitWidth: 312
    implicitHeight: row.implicitHeight + 12

    Rectangle {
        anchors.fill: parent
        radius: 16
        color: root.theme.bg

        UiSection {
            anchors.fill: parent
            theme: root.theme
        }

        Row {
            id: row
            x: 6
            y: 6
            spacing: 6

            UiLauncherCard {
                width: 147
                theme: root.theme
                name: "Firefox"
                status: "2 windows"
                fallbackIcon: "public"
                selected: true
                running: true
            }

            UiLauncherCard {
                width: 147
                theme: root.theme
                name: "Obsidian"
                status: "Not running"
                fallbackIcon: "description"
                selected: false
                running: false
            }
        }
    }
}
