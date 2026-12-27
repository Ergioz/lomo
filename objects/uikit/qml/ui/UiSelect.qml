// The decided select / dropdown trigger (entry `select`) as a real component: GNOME `AdwComboRow`-style inline row (30 high, no box at rest), trailing `11px` `fgMuted` value + `16px` `expand_more` chevron (rotates 180 deg when open); hover/focus highlights the whole row with `softHover` and a 2px accent left line. Adopted 2026-12-23 (option D).
import QtQuick

FocusScope {
    id: sel

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string label: ""
    property string value: ""
    property bool current: false
    property bool open: false
    signal clicked()

    implicitWidth: 240
    implicitHeight: 30
    activeFocusOnTab: enabled
    readonly property bool hot: enabled && (current || open || pointer.containsMouse || activeFocus)
    opacity: enabled ? 1 : 0.5
    scale: (enabled && pointer.pressed) ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    Keys.onSpacePressed: if (enabled) clicked()
    Keys.onReturnPressed: if (enabled) clicked()
    Keys.onEnterPressed: if (enabled) clicked()

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: sel.hot ? sel.theme.softHover : "transparent"
    }
    Rectangle {
        anchors.fill: parent
        radius: 8
        visible: sel.enabled && pointer.pressed
        color: Qt.rgba(sel.theme.fg.r, sel.theme.fg.g, sel.theme.fg.b, 0.10)
    }
    Rectangle {
        visible: sel.enabled && (sel.current || sel.activeFocus)
        width: 2
        height: 14
        radius: 1
        color: sel.theme.accent
        anchors.verticalCenter: parent.verticalCenter
    }

    Text {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, parent.width - trailing.width - 20)
        elide: Text.ElideRight
        text: sel.label
        color: sel.theme.fg
        font.family: sel.theme.uiFontFamily
        font.pixelSize: 11
        font.weight: Font.Medium
    }

    Row {
        id: trailing
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: sel.value
            color: sel.theme.fgMuted
            font.family: sel.theme.uiFontFamily
            font.pixelSize: 11
        }
        UiIcon {
            anchors.verticalCenter: parent.verticalCenter
            theme: sel.theme
            name: "expand_more"
            size: 16
            color: sel.theme.fgMuted
            rotation: sel.open ? 180 : 0
            Behavior on rotation { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: sel.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (sel.enabled) sel.clicked()
    }
}
