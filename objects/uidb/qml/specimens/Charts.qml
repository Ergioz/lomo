// Specimen of the charts entry: the real component `UiCharts` showing paired bar and line charts inside a notch `softCard`.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: c.implicitWidth
    implicitHeight: c.implicitHeight

    UiCharts {
        id: c
        theme: root.theme
    }
}
