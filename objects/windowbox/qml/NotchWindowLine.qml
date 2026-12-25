// One of the three thin lines on a window's band (resize, fullscreen, close, left to right):
// macOS-style, but coloured with the theme's own tones (the owner picks: accent for close).
// At rest a plain line; under the pointer it widens into a small pill (no icon: the
// colour says what it does, the band's tooltip says it in words). The hit area is the
// whole band height and 30px wide, much bigger than the 4px line.
import QtQuick

Item {
    id: line

    required property var theme
    property color tone: theme.danger
    // A state the line shows at rest (the resize line while the window is at half width).
    property bool active: false
    property string hint: ""
    property var keys: []
    property real hitHeight: 16
    readonly property bool hot: area.containsMouse

    signal activated()
    signal hovered(bool on)

    width: 30
    height: hitHeight

    Rectangle {
        anchors.centerIn: parent
        width: line.hot ? 26 : (line.active ? 24 : 16)
        height: line.hot ? 12 : 4
        radius: height / 2
        color: line.tone
        scale: area.pressed ? 0.92 : 1.0
        Behavior on width { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        Behavior on height { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 90 } }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: line.activated()
        onEntered: line.hovered(true)
        onExited: line.hovered(false)
    }
}
