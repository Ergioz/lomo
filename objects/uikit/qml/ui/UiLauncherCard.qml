// The decided launcher grid card (entry `launcher-grid-card`) as a real component: compact 60px horizontal row of a section (r4, no resting fill, `sectionCurrent` when selected/hovered), `38x38` `UiMediaArt`, name + status, and a trailing dense 26px `UiIconButton` (`tone: "accent"`) when selected.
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

    signal activated()
    signal actionClicked()

    implicitWidth: 147
    implicitHeight: 60
    width: implicitWidth
    height: 60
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
        anchors.margins: 8

        UiMediaArt {
            id: art
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            theme: card.theme
            width: 38
            height: 38
            source: card.source
            fallbackIcon: card.fallbackIcon
        }

        Column {
            anchors.left: art.right
            anchors.leftMargin: 8
            anchors.right: actionBtn.visible ? actionBtn.left : parent.right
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
            id: actionBtn
            visible: card.selected
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            theme: card.theme
            icon: card.running ? "open_in_new" : "play_arrow"
            label: card.running ? "Focus" : "Open"
            dense: true
            tone: "accent"
            onClicked: card.actionClicked()
        }
    }
}
