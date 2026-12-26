// Specimen of the detail-page entry: the real component `UiDetailPage` with a Bluetooth device: title line, summary card, two read-only value rows, two switch rows and the two bottom buttons; and the list row that opens it, with its drill chevron.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "bg"

    implicitWidth: 264 + 16
    implicitHeight: col.height + 16
    radius: 12
    color: theme.bg

    Column {
        id: col
        x: 8
        y: 8
        width: 264
        spacing: 12

        Rectangle {
            width: parent.width
            height: 38
            radius: 12
            color: spec.theme.softCard
            UiListRow {
                x: 4
                y: 4
                width: parent.width - 8
                theme: spec.theme
                icon: "bluetooth"
                title: "MX Keys"
                drillable: true
                current: true
                UiNotice { theme: spec.theme; text: "Paired · 64%" }
            }
        }

        UiDetailPage {
            width: parent.width
            theme: spec.theme
            title: "MX Keys · Details"
            summaryTag: "PAIRED"
            summaryLine: "F4:6D:04:19:AC:27 · Battery 64%"
            primaryText: "Connect"
            dangerText: "Forget"
            UiListRow {
                theme: spec.theme
                icon: "tag"
                title: "Address"
                clickable: false
                Text { text: "F4:6D:04:19:AC:27"; color: spec.theme.fgMuted; font.family: spec.theme.uiFontFamily; font.pixelSize: 10 }
            }
            UiListRow {
                theme: spec.theme
                icon: "alarm"
                title: "Wake"
                clickable: false
                Text { text: "Allowed"; color: spec.theme.fgMuted; font.family: spec.theme.uiFontFamily; font.pixelSize: 10 }
            }
            UiListRow {
                id: trusted
                property bool on: true
                theme: spec.theme
                icon: "verified_user"
                title: "Trusted"
                onClicked: on = !on
                UiSwitch { theme: spec.theme; checked: trusted.on }
            }
            UiListRow {
                id: blocked
                property bool on: false
                theme: spec.theme
                icon: "block"
                title: "Blocked"
                onClicked: on = !on
                UiSwitch { theme: spec.theme; checked: blocked.on }
            }
        }
    }
}
