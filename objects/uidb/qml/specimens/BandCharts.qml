// Specimen of the band-chart entry: `UiBandChart` with a day of 24 hours against yesterday and a week of 7 days.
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
            spacing: 16

            UiBandChart {
                width: col.width
                theme: root.theme
                cur: [0, 0, 0, 0, 0, 0, 0, 8, 34, 52, 41, 28, 12, 22, 47, 55, 31, 18, 0, 0, 0, 0, 0, 0]
                prev: [6, 0, 0, 0, 0, 0, 0, 20, 34, 30, 45, 50, 12, 10, 26, 55, 50, 18, 0, 0, 0, 0, 0, 0]
                labels: ["00", "06", "12", "18"]
                showLegend: true
                versus: "yesterday"
            }
            UiBandChart {
                width: col.width
                theme: root.theme
                cur: [5.2, 6.8, 4.1, 7.4, 5.0, 2.6, 3.1]
                prev: [4.0, 6.8, 5.9, 5.1, 6.2, 2.0, 3.1]
                labels: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                showLegend: true
                versus: "this week"
            }
        }
    }
}
