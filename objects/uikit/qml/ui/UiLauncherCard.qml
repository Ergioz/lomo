// The decided launcher grid card (entry `launcher-grid-card`) as a real component: compact 60px horizontal row of a section (r4, no resting fill, `sectionCurrent` when selected/hovered), `38x38` `UiMediaArt`, name + status, an accent dot on the cover of a running app, and when selected a trailing dense 26px `UiIconButton` (`tone: "accent"`), with "New window" for a running app, stacked under it in the grid card and beside it in a `row` (the List view: 38 high, a 30 cover).
import QtQuick

Rectangle {
    id: card

    required property var theme
    property string name: ""
    property string status: ""
    property string source: ""
    property string fallbackIcon: "public"
    property bool selected: false
    property bool running: false
    property bool row: false

    signal activated()
    signal actionClicked()
    signal newClicked()

    implicitWidth: 147
    implicitHeight: 60
    width: implicitWidth
    height: row ? 38 : 60
    radius: 4
    color: selected || cardMouse.containsMouse ? theme.sectionCurrent : Qt.alpha(theme.sectionCurrent, 0)

    Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }

    MouseArea {
        id: cardMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.activated()
    }

    Item {
        anchors.fill: parent
        anchors.margins: card.row ? 4 : 8

        UiMediaArt {
            id: art
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            theme: card.theme
            width: card.row ? 30 : 38
            height: card.row ? 30 : 38
            source: card.source
            fallbackIcon: card.fallbackIcon
        }

        Rectangle {
            visible: card.running
            x: art.x + art.width - 6
            y: art.y + art.height - 6
            width: 8
            height: 8
            radius: 4
            color: card.theme.accent
        }

        Column {
            anchors.left: art.right
            anchors.leftMargin: 8
            anchors.right: card.row && newBtn.visible ? newBtn.left : actionBtn.visible ? actionBtn.left : parent.right
            anchors.rightMargin: actionBtn.visible ? 6 : 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: card.name
                color: card.theme.fg
                font.family: card.theme.uiFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: card.status
                color: card.theme.fgMuted
                font.family: card.theme.uiFontFamily
                font.pixelSize: 9
                font.weight: Font.Medium
            }
        }

        UiIconButton {
            id: newBtn
            visible: card.selected && card.running
            x: card.row ? actionBtn.x - width - 3 : parent.width - width
            y: card.row ? (parent.height - height) / 2 : parent.height / 2 + 1
            theme: card.theme
            icon: "add"
            label: "New window"
            onClicked: card.newClicked()
        }

        UiIconButton {
            id: actionBtn
            visible: card.selected
            anchors.right: parent.right
            y: (parent.height - height) / 2 - (!card.row && newBtn.visible ? (height + 2) / 2 : 0)
            theme: card.theme
            icon: card.running ? "open_in_new" : "play_arrow"
            label: card.running ? "Focus" : "Open"
            dense: true
            tone: "accent"
            onClicked: card.actionClicked()
        }
    }
}
