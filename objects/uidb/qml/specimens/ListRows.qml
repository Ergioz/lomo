// Specimen of the list-row entry: the real component `UiListRow` in a card: a state at the right (a notice, a value), the second row current with its detail after the title, the last one disabled; and a short choose-one list (an audio output) with a selected row.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 330
    implicitHeight: col.height + 8
    radius: 12
    color: theme.softCard

    Column {
        id: col
        x: 4
        y: 4
        width: parent.width - 8
        spacing: 8
        Column {
            width: parent.width
            UiListRow {
                theme: spec.theme
                icon: "wifi"
                title: "Wi-Fi"
                active: true
                UiNotice { theme: spec.theme; text: "Connected"; tone: "success" }
            }
            UiListRow {
                theme: spec.theme
                icon: "bluetooth"
                title: "Bluetooth"
                active: true
                detail: "2 devices connected"
                current: true
                UiNotice { theme: spec.theme; text: "On"; tone: "neutral" }
            }
            UiListRow {
                theme: spec.theme
                icon: "bedtime"
                title: "Night light"
                Text { text: "Off"; color: spec.theme.fgMuted; font.family: spec.theme.uiFontFamily; font.pixelSize: 10 }
            }
            UiListRow {
                theme: spec.theme
                icon: "bluetooth"
                title: "MX Keys"
                drillable: true
                UiNotice { theme: spec.theme; text: "Paired · 64%" }
            }
            UiListRow {
                theme: spec.theme
                icon: "notifications_off"
                title: "Do not disturb"
                enabled: false
                Text { text: "Off"; color: spec.theme.fgMuted; font.family: spec.theme.uiFontFamily; font.pixelSize: 10 }
            }
        }
        Column {
            width: parent.width
            Repeater {
                model: ["Built-in audio", "Speakers", "Headphones"]
                UiListRow {
                    required property string modelData
                    required property int index
                    theme: spec.theme
                    icon: "volume_up"
                    title: modelData
                    selected: index === 1
                    current: index === 2
                }
            }
        }
        // The two-line settings row: the description under the title, a switch at the right.
        Column {
            width: parent.width
            UiListRow {
                theme: spec.theme
                icon: "shield"
                title: "Kill Switch"
                subtitle: "Block traffic if VPN drops"
                UiSwitch { theme: spec.theme; checked: true }
            }
            UiListRow {
                theme: spec.theme
                icon: "lan"
                title: "LAN Discovery"
                subtitle: "Allow local network devices"
                current: true
                UiSwitch { theme: spec.theme; checked: false }
            }
        }
    }
}
