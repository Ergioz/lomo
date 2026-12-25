// Specimen of the tile entry: the real component `UiTile` in the connectivity block of a notch panel at its real width (360): two tiles side by side (on, and off as the current item), a full-width tile, a disabled one and one without a chevron, the Power tiles (an action with a status that says how it runs, a dangerous one in red and one held at 60 percent with the sweep), over a card with two list rows.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "bg"

    implicitWidth: 360
    implicitHeight: col.height + 24
    radius: 24
    color: theme.bg

    Column {
        id: col
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 10

        Column {
            width: parent.width
            spacing: 6
            Row {
                width: parent.width
                spacing: 6
                UiTile { width: (parent.width - 6) / 2; theme: spec.theme; icon: "wifi"; title: "Wi-Fi"; status: "Home 5G"; active: true }
                UiTile { width: (parent.width - 6) / 2; theme: spec.theme; icon: "bluetooth"; title: "Bluetooth"; status: "Off"; current: true }
            }
            UiTile { width: parent.width; theme: spec.theme; icon: "vpn_key"; title: "VPN"; status: "Off" }
            Row {
                width: parent.width
                spacing: 6
                UiTile { width: (parent.width - 6) / 2; theme: spec.theme; icon: "cast"; title: "Cast"; status: "N/A"; enabled: false }
                UiTile { width: (parent.width - 6) / 2; theme: spec.theme; icon: "dark_mode"; title: "Night light"; status: "On"; active: true; drillable: false }
            }
        }
        Row {
            width: parent.width
            spacing: 6
            UiTile { width: (parent.width - 6) / 2; theme: spec.theme; icon: "bedtime"; title: "Suspend"; status: "Holding..."; drillable: false; holdProgress: 0.6 }
            UiTile { width: (parent.width - 6) / 2; theme: spec.theme; icon: "restart_alt"; title: "Reboot"; status: "Hold 0.75s"; drillable: false; danger: true; holdProgress: 0.35 }
        }
        Rectangle {
            width: parent.width
            height: rows.height + 12
            radius: 12
            color: spec.theme.softCard
            Column {
                id: rows
                x: 6
                y: 6
                width: parent.width - 12
                spacing: 4
                UiListRow { width: parent.width; theme: spec.theme; icon: "bolt"; title: "Power mode" }
                UiListRow { width: parent.width; theme: spec.theme; icon: "bedtime"; title: "Battery saver" }
            }
        }
    }
}
