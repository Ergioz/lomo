// Specimen of the waveform entry: the real component `UiWaveform` in playing and paused states inside a notch `softCard`.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 260
    implicitHeight: row.implicitHeight + 24

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Row {
            id: row
            anchors.centerIn: parent
            spacing: 24

            Row {
                spacing: 8
                UiWaveform { theme: root.theme; playing: true }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Playing"
                    color: root.theme.fg
                    font.family: root.theme.uiFontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }

            Row {
                spacing: 8
                UiWaveform { theme: root.theme; playing: false }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Paused"
                    color: root.theme.fgMuted
                    font.family: root.theme.uiFontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
            }
        }
    }
}
