// Specimen of the segmented-control entry: the real component `UiSegmented`, once as a single choice (the second item the current one) and once as a multiple choice (the days of the week, Monday to Friday on).
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 340
    implicitHeight: col.height + 12
    radius: 12
    color: theme.softCard

    Column {
        id: col
        x: 6
        y: 6
        width: parent.width - 12
        spacing: 6
        UiSegmented {
            width: parent.width
            theme: spec.theme
            items: ["Dark", "Auto", "Light"]
            currentIndex: 0
            hotIndex: 1
        }
        UiSegmented {
            id: days
            width: parent.width
            theme: spec.theme
            items: ["M", "T", "W", "T", "F", "S", "S"]
            multi: true
            selectedSet: [true, true, true, true, true, false, false]
            onItemToggled: i => { const a = selectedSet.slice(); a[i] = !a[i]; selectedSet = a; }
        }
    }
}
