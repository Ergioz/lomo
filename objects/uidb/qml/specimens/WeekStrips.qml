// Specimen of the week-strip entry: `UiWeekStrip` with this week shown and with an older week chosen.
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

            Repeater {
                model: [7, 4]
                UiWeekStrip {
                    required property int modelData
                    property int week: modelData
                    width: col.width
                    theme: root.theme
                    values: [31, 38, 29, 44, 35, 41, 27, 22]
                    chosen: week
                    onPicked: index => week = index
                }
            }
        }
    }
}
