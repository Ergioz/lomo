// The decided week strip (entry `week-strip`) as a real component: a bar per week, the chosen one in accent and the others in softAccent, a dot under the last one (this week). A click chooses.
import QtQuick

Row {
    id: strip

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // One total per week, oldest first: the last is this week.
    property var values: []
    // The index of the week being looked at.
    property int chosen: values.length - 1
    readonly property real peak: Math.max(1, ...values)

    signal picked(int index)

    width: 276
    spacing: 3
    height: 48

    Repeater {
        model: strip.values
        Item {
            id: week
            required property real modelData
            required property int index
            readonly property bool isChosen: index === strip.chosen
            width: (strip.width - (strip.values.length - 1) * strip.spacing) / strip.values.length
            height: 48

            Rectangle {
                y: 40 - height
                width: parent.width
                height: Math.max(4, week.modelData / strip.peak * 40)
                radius: 4
                color: week.isChosen ? strip.theme.accent : strip.theme.whiteInSection(strip) ? strip.theme.softAccentFill : strip.theme.softAccent

                Rectangle {
                    anchors.fill: parent
                    radius: 4
                    visible: hit.containsMouse && !week.isChosen
                    color: Qt.rgba(strip.theme.fg.r, strip.theme.fg.g, strip.theme.fg.b, 0.10)
                }
            }
            Rectangle {
                visible: week.index === strip.values.length - 1
                anchors.horizontalCenter: parent.horizontalCenter
                y: 44
                width: 4
                height: 4
                radius: 2
                color: strip.theme.fg
            }
            MouseArea {
                id: hit
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: strip.picked(week.index)
            }
        }
    }
}
