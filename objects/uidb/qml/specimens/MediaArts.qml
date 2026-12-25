// Specimen of the media-art entry: the real component `UiMediaArt` inside a notch `softCard` (empty fallback and compact chip fallback).
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 276
    implicitHeight: col.implicitHeight + 12

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Column {
            id: col
            x: 6
            y: 6
            width: parent.width - 12
            spacing: 8

            Row {
                spacing: 8
                UiMediaArt {
                    theme: root.theme
                    width: 48
                    height: 48
                    fallbackIcon: "music_note"
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3
                    Text {
                        text: "Nothing playing"
                        color: root.theme.fg
                        font.family: root.theme.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "48px · r6 · softIconWell fallback"
                        color: root.theme.fgMuted
                        font.family: root.theme.uiFontFamily
                        font.pixelSize: 10
                    }
                }
            }

            Row {
                spacing: 8
                UiMediaArt {
                    theme: root.theme
                    width: 24
                    height: 24
                    artRadius: 4
                    fallbackIcon: "image"
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "24px compact chip · r4"
                    color: root.theme.fgMuted
                    font.family: root.theme.uiFontFamily
                    font.pixelSize: 10
                }
            }
        }
    }
}
