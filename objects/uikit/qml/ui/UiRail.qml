// The main tabs of a page or an app as a rail on the left of its card (entry `panel-header`): 26px icon items 6 apart, the selected one with the glyph in accent and a 2px accent bar on the card's edge side; hover is the `softHover` tone.
import QtQuick

Column {
    id: rail

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // Objects { icon: "tune", name: "accessible name" }.
    property var items: []
    property int currentIndex: 0
    signal selected(int index)

    spacing: 6

    Repeater {
        model: rail.items
        Item {
            id: entry
            required property var modelData
            required property int index
            readonly property bool on: index === rail.currentIndex
            width: 26
            height: 26
            activeFocusOnTab: true
            Accessible.role: Accessible.PageTab
            Accessible.name: modelData.name
            Keys.onReturnPressed: rail.selected(index)
            Keys.onSpacePressed: rail.selected(index)

            Rectangle {
                anchors.fill: parent
                radius: 6
                color: pointer.containsMouse || entry.activeFocus ? rail.theme.softHover : "transparent"
            }
            Rectangle {
                visible: entry.on
                x: -4
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 16
                radius: 1
                color: rail.theme.accent
            }
            UiIcon {
                anchors.centerIn: parent
                theme: rail.theme
                name: entry.modelData.icon
                size: 16
                color: entry.on ? rail.theme.accent : rail.theme.fgMuted
            }
            MouseArea {
                id: pointer
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: rail.selected(entry.index)
            }
            UiTooltip {
                theme: rail.theme
                shown: pointer.containsMouse && !delay.running
                label: entry.modelData.name
                anchorW: entry.width
                anchorH: entry.height
            }
            Timer {
                id: delay
                interval: 500
                running: pointer.containsMouse
            }
        }
    }
}
