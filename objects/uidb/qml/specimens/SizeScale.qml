// Specimen of the size-scale entry: each of the four heights drawn as a real bar of exactly that height, with its formula and the places it is for.
import QtQuick

Column {
    id: spec

    property var theme
    property string ground: "bg"

    spacing: 8

    Repeater {
        model: [
            { n: 22, name: "compact", f: "14 + 2 x 4", role: "not clickable: status bar, tooltip, hint footer" },
            { n: 26, name: "small", f: "14 + 2 x 6", role: "dense places: icon wells, rows inside a card, clickable minimum" },
            { n: 30, name: "medium", f: "14 + 2 x 8", role: "default: button, tab, toolbar item, sidebar row, list row" },
            { n: 38, name: "large", f: "14 + 2 x 12", role: "carries the eye: text field, icon bar, notch bar" }
        ]
        Row {
            required property var modelData
            spacing: 12
            Rectangle {
                width: 150
                height: modelData.n
                radius: 4
                color: spec.theme.softAccent
                Text { anchors.centerIn: parent; text: modelData.name; color: spec.theme.accent; font.family: spec.theme.uiFontFamily; font.pixelSize: 11 }
            }
            Text {
                width: 26
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignRight
                text: modelData.n
                color: spec.theme.fg
                font.family: spec.theme.uiFontFamily
                font.pixelSize: 15
                font.weight: Font.Bold
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.f + ": " + modelData.role
                color: spec.theme.fgMuted
                font.family: spec.theme.uiFontFamily
                font.pixelSize: 11
            }
        }
    }
}
