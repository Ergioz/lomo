// Specimen of the radius entry: the two concentric chains in use (the window, the notch panel), each drawn nested with its paddings and labelled with the radius of every level.
import QtQuick

Row {
    id: spec

    property var theme
    property string ground: "bg"

    spacing: 30

    // One chain: `radii` = block, card, control, inner; `pads` = the padding between each level and the next.
    component Chain: Column {
        id: chain
        property string title: ""
        property string note: ""
        property var radii: [16, 8, 4, 4]
        property var pads: [8, 4, 3]
        spacing: 8

        Text { text: chain.title; color: spec.theme.fg; font.family: spec.theme.uiFontFamily; font.pixelSize: 12; font.weight: Font.Bold }
        Rectangle {
            width: 220
            height: 132
            radius: chain.radii[0]
            color: spec.theme.softCard
            Rectangle {
                x: chain.pads[0]
                y: chain.pads[0]
                width: parent.width - 2 * chain.pads[0]
                height: parent.height - 2 * chain.pads[0]
                radius: chain.radii[1]
                color: spec.theme.softHover
                Rectangle {
                    x: chain.pads[1]
                    y: chain.pads[1]
                    width: parent.width - 2 * chain.pads[1]
                    height: parent.height - 2 * chain.pads[1]
                    radius: chain.radii[2]
                    color: spec.theme.softDeep
                    Rectangle {
                        x: chain.pads[2]
                        y: chain.pads[2]
                        width: parent.width - 2 * chain.pads[2]
                        height: parent.height - 2 * chain.pads[2]
                        radius: chain.radii[3]
                        color: spec.theme.softAccent
                    }
                }
            }
        }
        Text {
            width: 220
            text: "radius " + chain.radii.join(" > ") + "\npadding " + chain.pads.join(" > ") + "\n" + chain.note
            color: spec.theme.fgMuted
            font.family: spec.theme.uiFontFamily
            font.pixelSize: 10
            lineHeight: 1.15
            wrapMode: Text.WordWrap
        }
    }

    Chain { title: "Window (root block 16)"; radii: [16, 8, 4, 4]; pads: [8, 4, 3]; note: "block > card > control > inner. Sidebar, content, toolbar; cards; buttons, rows, tabs; segments" }
    Chain { title: "Notch panel (root island 24)"; radii: [24, 12, 6, 4]; pads: [12, 6, 3]; note: "island > card > control > inner. Margin 12; slider cards and tiles; buttons and rows; segments" }
}
