// Specimen of the interaction-states entry: the current item (mouse over it or keyboard on it) of a tab strip (the real `UiTabStrip`) and of a list (drawn here, there is no list-row component yet), the same look for both inputs: a 1px accent line and a pill under a tab, a soft tone plus a 2px accent line at the left of a row.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 250
    implicitHeight: col.height + 12
    radius: 12
    color: theme.softCard

    Column {
        id: col
        x: 6
        y: 6
        width: parent.width - 12
        spacing: 6
        Text {
            text: "Mouse or keys on the 2nd item: the same"
            color: spec.theme.fgMuted
            font.family: spec.theme.uiFontFamily
            font.pixelSize: 10
        }
        UiTabStrip {
            theme: spec.theme
            tabs: ["Home", "Projects", "Notes"]
            currentIndex: 0
            hotIndex: 1
        }
        Column {
            width: parent.width
            Repeater {
                model: ["Wi-Fi", "Bluetooth", "Night light"]
                Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool cur: index === 1
                    width: parent.width
                    height: 30
                    radius: 6
                    color: cur ? spec.theme.softHover : "transparent"
                    Rectangle { x: 4; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22; radius: 4; color: spec.theme.softIconWell }
                    Text { x: 34; anchors.verticalCenter: parent.verticalCenter; text: modelData; color: spec.theme.fg; font.family: spec.theme.uiFontFamily; font.pixelSize: 11 }
                    Rectangle { visible: row.cur; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 14; radius: 1; color: spec.theme.accent }
                }
            }
        }
    }
}
