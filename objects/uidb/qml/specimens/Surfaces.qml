// Specimen of the surfaces entry: one page card with its title and view switch, and two recessed sections of rows, one row current.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "bg"

    implicitWidth: 320
    implicitHeight: card.height + 24
    radius: 24
    color: theme.bg

    Rectangle {
        id: card
        x: 12
        y: 12
        width: parent.width - 24
        height: col.height + 12
        radius: 12
        color: spec.theme.softCard

        Column {
            id: col
            x: 6
            y: 6
            width: parent.width - 12
            spacing: 12
            UiPanelHeader { width: parent.width; theme: spec.theme; title: "Bluetooth"; subtitle: "Paired & nearby"; showBack: true }
            UiTabStrip { theme: spec.theme; tabs: ["Devices", "Settings"] }
            Repeater {
                model: [["MX Keys"], ["WH-1000XM4", "Pixel Buds"]]
                Rectangle {
                    id: section
                    required property var modelData
                    required property int index
                    width: col.width
                    height: rows.height + 12
                    radius: 6
                    color: spec.theme.bg
                    Column {
                        id: rows
                        x: 6
                        y: 6
                        width: parent.width - 12
                        Repeater {
                            model: section.modelData
                            UiListRow {
                                required property string modelData
                                theme: spec.theme
                                icon: "bluetooth"
                                title: modelData
                                current: section.index === 1 && modelData === "Pixel Buds"
                            }
                        }
                    }
                }
            }
        }
    }
}
