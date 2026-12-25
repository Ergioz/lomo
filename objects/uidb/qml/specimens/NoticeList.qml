// Specimen of the notice entry: the real component `UiNotice` at the right of four rows, one for each tone.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 330
    implicitHeight: col.height + 12
    radius: 12
    color: theme.softCard

    Column {
        id: col
        x: 6
        y: 6
        width: parent.width - 12
        Repeater {
            model: [
                { name: "Headset", state: "Connected", tone: "success" },
                { name: "Keyboard", state: "Paired", tone: "neutral" },
                { name: "Speaker", state: "Connecting", tone: "warning" },
                { name: "Phone", state: "Blocked", tone: "danger" }
            ]
            Item {
                required property var modelData
                width: parent.width
                height: 30
                Rectangle { x: 4; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 4; color: spec.theme.softIconWell }
                Text { x: 34; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; color: spec.theme.fg; font.family: spec.theme.uiFontFamily; font.pixelSize: 11 }
                UiNotice {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    theme: spec.theme
                    text: modelData.state
                    tone: modelData.tone
                }
            }
        }
    }
}
