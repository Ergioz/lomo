// Specimen of the spacing entry: each allowed distance drawn as a square of exactly that many pixels, with its number and the places it is used for.
import QtQuick

Column {
    id: spec

    property var theme
    property string ground: "bg"

    spacing: 7

    Repeater {
        model: [
            { n: 3, role: "padding of a well or a track around its chips and segments", fixed: true },
            { n: 4, role: "card padding in a window; gap between rows and between items of a row", fixed: true },
            { n: 6, role: "card padding in the notch; gap between the blocks of a window and window body padding; gap between tiles", fixed: true },
            { n: 8, role: "inset of a block in a window; gap between cards", fixed: true },
            { n: 12, role: "margin of the notch panel; gap between sections", fixed: true },
            { n: 16, role: "larger gaps between groups (provisional)", fixed: false },
            { n: 24, role: "edge of a panel, large separations (provisional)", fixed: false }
        ]
        Row {
            required property var modelData
            spacing: 12
            Item {
                width: 28
                height: 28
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: modelData.n
                    height: modelData.n
                    radius: 1
                    color: modelData.fixed ? spec.theme.accent : spec.theme.fgMuted
                }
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
                text: modelData.role
                color: spec.theme.fgMuted
                font.family: spec.theme.uiFontFamily
                font.pixelSize: 11
            }
        }
    }
}
