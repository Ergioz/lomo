// Specimen of the switch entry: the real component `UiSwitch` in the trailing slot of four `UiListRow`, two on and two off; a click on a row flips its switch.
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
        Repeater {
            model: [
                { icon: "bedtime", title: "Night light", on: true },
                { icon: "notifications_off", title: "Do not disturb", on: false },
                { icon: "wifi", title: "Wi-Fi", on: true },
                { icon: "bluetooth", title: "Bluetooth", on: false, off: true }
            ]
            UiListRow {
                id: row
                required property var modelData
                property bool on: modelData.on
                theme: spec.theme
                enabled: !(modelData.off === true)
                icon: modelData.icon
                title: modelData.title
                current: hovered
                property bool hovered: false
                onPointerMoved: hovered = true
                onClicked: on = !on
                UiSwitch { theme: spec.theme; checked: row.on }
            }
        }
    }
}
