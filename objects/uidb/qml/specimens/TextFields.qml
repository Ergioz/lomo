// Specimen of the text-field entry: the real component `UiTextField` in a notch card (at rest, focused, and disabled).
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 280
    implicitHeight: col.implicitHeight + 12

    Rectangle {
        width: root.implicitWidth
        height: root.implicitHeight
        radius: 12
        color: root.theme.softCard

        Column {
            id: col
            x: 6
            y: 6
            width: parent.width - 12
            spacing: 6

            UiTextField {
                width: parent.width
                theme: root.theme
                icon: "search"
                placeholder: "Search apps…"
            }

            UiTextField {
                width: parent.width
                theme: root.theme
                icon: "search"
                text: "Fire"
                previewFocused: true
            }

            UiTextField {
                width: parent.width
                theme: root.theme
                icon: "lock"
                placeholder: "Disabled field"
                enabled: false
            }

            UiTextField {
                id: warned
                width: parent.width
                theme: root.theme
                message: "Write a title, e.g. dinner tomorrow 20:00"
                trailingInset: 58
                onEdited: message = ""

                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    UiIconButton { theme: root.theme; icon: "close"; label: "Cancel" }
                    UiIconButton { theme: root.theme; icon: "check"; label: "Save event"; tone: "accent" }
                }
            }
        }
    }
}
