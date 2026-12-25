// Specimen of the select entry: the real component `UiSelect` inside a `softCard`, showing rest, current/hover, open (rotated chevron) and disabled states.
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

        UiSelect { width: parent.width; theme: spec.theme; label: "Sort by"; value: "Name" }
        UiSelect { width: parent.width; theme: spec.theme; label: "Date format"; value: "ISO 8601"; current: true }
        UiSelect { width: parent.width; theme: spec.theme; label: "Theme"; value: "Ocean"; open: true }
        UiSelect { width: parent.width; theme: spec.theme; label: "Language"; value: "English"; enabled: false }
    }
}
