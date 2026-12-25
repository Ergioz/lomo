// Specimen of the content-card entry: the real `UiContentCard` (CPU current in `softHover`, GPU and RAM at rest in `softCard`, no outline or line).
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "bg"

    implicitWidth: 320
    implicitHeight: col.height + 24
    radius: 24
    color: theme.bg

    Column {
        id: col
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 6

        Row {
            width: col.width
            spacing: 6
            UiContentCard {
                width: (col.width - 6) / 2
                height: 68
                theme: spec.theme
                current: true
                Row {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8
                    UiRingGauge { anchors.verticalCenter: parent.verticalCenter; theme: spec.theme; percent: 8; diameter: 52; strokeWidth: 6 }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text { text: "CPU"; color: spec.theme.fgMuted; font.family: spec.theme.uiFontFamily; font.pixelSize: 10; font.weight: Font.DemiBold }
                        Text { text: "1.2 GHz"; color: spec.theme.fg; font.family: spec.theme.uiFontFamily; font.pixelSize: 12; font.weight: Font.Bold }
                    }
                }
            }
            UiContentCard {
                width: (col.width - 6) / 2
                height: 68
                theme: spec.theme
                Row {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 8
                    UiRingGauge { anchors.verticalCenter: parent.verticalCenter; theme: spec.theme; percent: 2; diameter: 52; strokeWidth: 6 }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3
                        Text { text: "GPU"; color: spec.theme.fgMuted; font.family: spec.theme.uiFontFamily; font.pixelSize: 10; font.weight: Font.DemiBold }
                        Text { text: "Intel"; color: spec.theme.fg; font.family: spec.theme.uiFontFamily; font.pixelSize: 12; font.weight: Font.Bold }
                    }
                }
            }
        }
        UiContentCard {
            width: col.width
            height: 44
            theme: spec.theme
            Row {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Text { text: "RAM"; color: spec.theme.fgMuted; font.family: spec.theme.uiFontFamily; font.pixelSize: 11; font.weight: Font.DemiBold }
                Text { text: "3.1 GB of 31 GB"; color: spec.theme.fg; font.family: spec.theme.uiFontFamily; font.pixelSize: 11; font.weight: Font.Bold }
            }
        }
    }
}
