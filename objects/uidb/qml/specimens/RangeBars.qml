// Specimen of the range-bar entry: the real component `UiRangeBar` in four rows from cold to hot under the `Min` and `Max` headers, with the temperature now on the first.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 264
    implicitHeight: col.height + 24
    radius: 12
    color: theme.softCard

    component Cell: Text {
        anchors.verticalCenter: parent.verticalCenter
        font.family: spec.theme.uiFontFamily
        font.pixelSize: 12
        color: spec.theme.fg
    }

    Column {
        id: col
        x: 12
        y: 12

        Row {
            height: 22
            spacing: 8
            Cell { width: 40; text: "" }
            Cell { width: 28; horizontalAlignment: Text.AlignRight; text: "Min"; color: spec.theme.fgMuted; font.pixelSize: 10 }
            Item { width: 110; height: 1 }
            Cell { text: "Max"; color: spec.theme.fgMuted; font.pixelSize: 10 }
        }

        Repeater {
            model: [
                { day: "Today", min: -1, max: 7, now: 3 },
                { day: "Sun", min: 6, max: 14, now: NaN },
                { day: "Mon", min: 15, max: 25, now: NaN },
                { day: "Tue", min: 24, max: 33, now: NaN }
            ]

            Row {
                id: row
                required property var modelData
                height: 26
                spacing: 8
                Cell { width: 40; text: row.modelData.day }
                Cell { width: 28; horizontalAlignment: Text.AlignRight; color: spec.theme.fgMuted; text: row.modelData.min + "°" }
                UiRangeBar {
                    anchors.verticalCenter: parent.verticalCenter
                    theme: spec.theme
                    min: row.modelData.min
                    max: row.modelData.max
                    weekMin: -1
                    weekMax: 33
                    now: row.modelData.now
                }
                Cell { text: row.modelData.max + "°"; font.weight: Font.DemiBold }
            }
        }
    }
}
