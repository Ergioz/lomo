// Specimen of the checkbox entry: the real component `UiCheckbox` inside a `softCard`, showing unchecked, checked, indeterminate and disabled states.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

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

        UiCheckbox { width: parent.width; theme: spec.theme; label: "Show hidden files" }
        UiCheckbox { width: parent.width; theme: spec.theme; label: "Confirm before delete"; checked: true }
        UiCheckbox { width: parent.width; theme: spec.theme; label: "Auto-select folders"; indeterminate: true }
        UiCheckbox { width: parent.width; theme: spec.theme; label: "Read-only option"; checked: true; enabled: false }
    }
}
