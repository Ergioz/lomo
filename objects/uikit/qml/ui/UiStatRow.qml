// The decided row of statistics (entry `stat-row`) as a real component: equal columns, each a value (14 semibold) over its label (9 muted), centred.
import QtQuick

Row {
    id: stats

    required property var theme
    // [{ value, label }], two to four of them.
    property var items: []

    Repeater {
        model: stats.items
        Column {
            required property var modelData
            width: stats.width / stats.items.length
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.modelData.value
                color: stats.theme.fg
                font.family: stats.theme.uiFontFamily
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: parent.modelData.label
                color: stats.theme.fgMuted
                font.family: stats.theme.uiFontFamily
                font.pixelSize: 9
            }
        }
    }
}
