// Specimen of the surfaces entry: one page card with the rail of main tabs, its title, folder view tabs and the recessed section they switch, one row current.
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

        UiRail {
            x: 6
            y: 8
            theme: spec.theme
            items: [{ icon: "tune", name: "Controls" }, { icon: "show_chart", name: "Monitor" }, { icon: "power_settings_new", name: "Power" }]
        }

        Column {
            id: col
            x: 38
            y: 6
            width: parent.width - 44

            UiPanelHeader { width: parent.width; theme: spec.theme; title: "Control Center"; subtitle: "100% · Full" }
            UiTabStrip { folder: true; theme: spec.theme; tabs: ["Devices", "Settings"] }
            Rectangle {
                width: parent.width
                height: rows.height + 12
                radius: 6
                color: spec.theme.sectionFill
                Rectangle { width: 12; height: 12; color: spec.theme.sectionFill }
                Column {
                    id: rows
                    x: 6
                    y: 6
                    width: parent.width - 12
                    UiListRow { theme: spec.theme; icon: "bluetooth"; title: "MX Keys" }
                    UiListRow { theme: spec.theme; icon: "bluetooth"; title: "Pixel Buds"; keyboardFocused: true; currentFill: spec.theme.sectionCurrent }
                }
            }
        }
    }
}
