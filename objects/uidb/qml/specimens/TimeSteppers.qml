// Specimen of the time-stepper entry: a Start and End pair, one button reached with the keys, and the pair switched off.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 292
    implicitHeight: col.implicitHeight + 16

    component Pair: Row {
        id: pair
        property bool keys: false
        spacing: 6
        Repeater {
            model: [{ label: "Start", at: 1110 }, { label: "End", at: 420 }]
            UiTimeStepper {
                required property var modelData
                required property int index
                property int time: modelData.at
                width: (pair.width - 6) / 2
                theme: root.theme
                label: modelData.label
                minutes: time
                laterCurrent: pair.keys && index === 0
                onStepped: delta => time = (time + delta + 1440) % 1440
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Column {
            id: col
            x: 8
            y: 8
            width: parent.width - 16
            spacing: 8

            Pair { width: parent.width }
            Pair { width: parent.width; enabled: false }
            Pair { width: parent.width; keys: true }
        }
    }
}
