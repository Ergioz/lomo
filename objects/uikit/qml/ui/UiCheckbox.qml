// The decided checkbox (entry `checkbox`) as a real component: flat 16x16 r4 box, no border, `softIconWell` when unchecked, `softAccent` with a 10px `accent` check/dash when checked/indeterminate; the whole 30px row is the click and keyboard target (Space/Enter toggle). Adopted 2026-12-23 (round 2 option A).
import QtQuick

FocusScope {
    id: cb

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property bool checked: false
    property bool indeterminate: false
    property string label: ""
    property bool current: false
    readonly property bool active: checked || indeterminate
    signal toggled(bool checked)

    implicitWidth: 220
    implicitHeight: 30
    activeFocusOnTab: enabled
    readonly property bool hot: enabled && (current || pointer.containsMouse || activeFocus)
    opacity: enabled ? 1 : 0.5
    scale: (enabled && pointer.pressed) ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    function flip() {
        if (!enabled) return;
        const next = indeterminate ? true : !checked;
        indeterminate = false;
        checked = next;
        toggled(next);
    }

    Keys.onSpacePressed: flip()
    Keys.onReturnPressed: flip()
    Keys.onEnterPressed: flip()

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: cb.hot ? cb.theme.softHover : "transparent"
    }
    Rectangle {
        anchors.fill: parent
        radius: 8
        visible: cb.enabled && pointer.pressed
        color: Qt.rgba(cb.theme.fg.r, cb.theme.fg.g, cb.theme.fg.b, 0.10)
    }
    Rectangle {
        visible: cb.enabled && (cb.current || cb.activeFocus)
        width: 2
        height: 14
        radius: 1
        color: cb.theme.accent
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
            radius: 4
            color: cb.active ? cb.theme.softAccent : cb.theme.softIconWell

            UiIcon {
                visible: cb.active
                anchors.centerIn: parent
                theme: cb.theme
                name: cb.indeterminate ? "remove" : "check"
                size: 10
                color: cb.theme.accent
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 24
            text: cb.label
            elide: Text.ElideRight
            color: cb.theme.fg
            font.family: cb.theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.Medium
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: cb.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: cb.flip()
    }
}
