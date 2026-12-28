// The decided radio button (entry `radio`) as a real component: flat 16x16 circle, `softIconWell` at rest, a 6px `accent` dot on `softAccent` when chosen; the whole 30px row is the click and keyboard target (Space/Enter choose). The owner holds the choice among the rows. Adopted 2026-12-28 (round 1 option A).
import QtQuick

FocusScope {
    id: radio

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property bool checked: false
    property string label: ""
    property bool current: false
    signal chosen

    implicitWidth: 220
    implicitHeight: 30
    activeFocusOnTab: enabled
    readonly property bool hot: enabled && (current || pointer.containsMouse || activeFocus)
    opacity: enabled ? 1 : 0.5
    scale: (enabled && pointer.pressed) ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    function choose() {
        if (enabled && !checked) chosen();
    }

    Keys.onSpacePressed: choose()
    Keys.onReturnPressed: choose()
    Keys.onEnterPressed: choose()

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: radio.hot ? radio.theme.softHover : "transparent"
    }
    Rectangle {
        anchors.fill: parent
        radius: 8
        visible: radio.enabled && pointer.pressed
        color: Qt.rgba(radio.theme.fg.r, radio.theme.fg.g, radio.theme.fg.b, 0.10)
    }
    Rectangle {
        visible: radio.enabled && (radio.current || radio.activeFocus)
        width: 2
        height: 14
        radius: 1
        color: radio.theme.accent
        anchors.verticalCenter: parent.verticalCenter
    }

    Row {
        x: 8
        width: parent.width - 16
        height: parent.height
        spacing: 8

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 16
            height: 16
            radius: 8
            color: radio.checked ? radio.theme.softAccent : radio.theme.softIconWell

            Rectangle {
                visible: radio.checked
                anchors.centerIn: parent
                width: 6
                height: 6
                radius: 3
                color: radio.theme.accent
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 24
            text: radio.label
            elide: Text.ElideRight
            color: radio.theme.fg
            font.family: radio.theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: radio.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: radio.choose()
    }
}
