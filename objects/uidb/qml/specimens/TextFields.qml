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
        }
    }
}
