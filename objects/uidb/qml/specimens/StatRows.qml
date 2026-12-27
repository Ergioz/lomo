// Specimen of the stat-row entry: the real component `UiStatRow` with the four figures of Focus history.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root

    property var theme
    property string ground: "softCard"

    implicitWidth: 320
    implicitHeight: stats.implicitHeight

    UiStatRow {
        id: stats
        width: parent.width
        theme: root.theme
        items: [{ value: "0m", label: "today" }, { value: "3h 03m", label: "this week" }, { value: "28m", label: "avg session" }, { value: "75%", label: "completed" }]
    }
}
