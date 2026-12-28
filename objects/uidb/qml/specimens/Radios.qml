// Specimen of the radio entry: the real component `UiRadio` inside a `softCard`, three rows of one choice (click or Space moves it) and a disabled row.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"
    property int choice: 1

    implicitWidth: 264
    implicitHeight: col.height + 12
    radius: 16
    color: theme.softCard

    Column {
        id: col
        x: 6
        y: 6
        width: parent.width - 12
        spacing: 0

        Repeater {
            model: ["Automatic", "Off", "Custom"]

            UiRadio {
                required property string modelData
                required property int index
                width: col.width
                theme: spec.theme
                label: modelData
                checked: spec.choice === index
                onChosen: spec.choice = index
            }
        }
        UiRadio { width: parent.width; theme: spec.theme; label: "Read-only option"; checked: true; enabled: false }
    }
}
