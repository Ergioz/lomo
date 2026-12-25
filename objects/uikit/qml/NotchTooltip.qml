// Shared tooltip of the notch: a short label and, optionally, the keys that do the same thing.
// The notch surface colour (theme.bg), no outline, no shadow, radius 8, text at NotchMetrics.fontBody and
// compact NotchKeycaps. Used by the window
// band; the same look is written for Obsidian's own tooltips in `objects/lomo-ctl/rs/src/targets/obsidian_notch.css`.
// The owner places it (x / y) and sets `shown`; it never takes the pointer.
import QtQuick

Item {
    id: root

    required property var theme
    property string label: ""
    // Key caps shown after the label ("Mod", "C"); empty for a plain text tooltip.
    property var keys: []
    property bool shown: label !== ""

    visible: shown
    width: row.width + 16
    height: 22

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: root.theme.softHover
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            color: root.theme.fg
            font.family: root.theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontBody
        }
        Repeater {
            model: root.keys
            delegate: NotchKeycap {
                required property string modelData
                theme: root.theme
                label: modelData
                compact: true
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
