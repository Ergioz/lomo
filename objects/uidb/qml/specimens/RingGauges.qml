// Specimen of the ring-gauge entry: the real component `UiRingGauge` showing CPU (42%), MEM (76%), GPU (91%), and unavailable.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 268
    implicitHeight: row.implicitHeight + 24

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 16

            Column {
                spacing: 6
                UiRingGauge { theme: root.theme; percent: 42 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "CPU"; color: root.theme.fgMuted; font.family: root.theme.uiFontFamily; font.pixelSize: 10; font.weight: Font.Medium }
            }
            Column {
                spacing: 6
                UiRingGauge { theme: root.theme; percent: 76 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "MEM"; color: root.theme.fgMuted; font.family: root.theme.uiFontFamily; font.pixelSize: 10; font.weight: Font.Medium }
            }
            Column {
                spacing: 6
                UiRingGauge { theme: root.theme; percent: 91 }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "GPU"; color: root.theme.fgMuted; font.family: root.theme.uiFontFamily; font.pixelSize: 10; font.weight: Font.Medium }
            }
            Column {
                spacing: 6
                UiRingGauge { theme: root.theme; available: false }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "N/A"; color: root.theme.fgMuted; font.family: root.theme.uiFontFamily; font.pixelSize: 10; font.weight: Font.Medium }
            }
        }
    }
}
