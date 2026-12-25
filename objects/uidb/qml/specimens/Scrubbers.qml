// Specimen of the scrubber entry: the real component `UiScrubber` inside a notch `softCard` (at rest, hovered/active, and non-seekable).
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
            spacing: 8

            UiScrubber {
                width: parent.width
                theme: root.theme
                ratio: 0.35
                leftTime: "1:14"
                rightTime: "-2:38"
            }

            UiScrubber {
                width: parent.width
                theme: root.theme
                ratio: 0.58
                leftTime: "2:05"
                rightTime: "-1:47"
                previewActive: true
            }

            UiScrubber {
                width: parent.width
                theme: root.theme
                ratio: 0.15
                leftTime: "--:--"
                rightTime: "--:--"
                canSeek: false
            }
        }
    }
}
