// Specimen of the schedule-bar entry: `UiScheduleBar` for a window over midnight, one inside the day, and switched off.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 292
    implicitHeight: col.implicitHeight + 16

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Column {
            id: col
            x: 8
            y: 8
            width: parent.width - 16
            spacing: 12

            UiScheduleBar {
                width: parent.width
                theme: root.theme
                start: 1110
                end: 420
            }
            UiScheduleBar {
                width: parent.width
                theme: root.theme
                start: 540
                end: 1020
            }
            UiScheduleBar {
                width: parent.width
                theme: root.theme
                start: 1140
                end: 420
                enabled: false
            }
        }
    }
}
