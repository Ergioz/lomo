// One pill of a notch strip that carries a drawn mark instead of text: 30x22, radius 8, a
// soft fill under the pointer (the shape of the clock / media / theme / battery slots). The
// marks are 2px strokes with round ends, like the bars of the notch's own icons, never a thin
// outline glyph. Kinds: "exit" (four corners pointing inward: leave fullscreen), "close" (two
// crossing strokes), "expand" (a chevron down: bring something down).
import QtQuick
import QtQuick.Shapes

Item {
    id: slot

    required property var theme
    property string kind: ""
    property color tone: theme.fg

    signal clicked()

    width: 30
    height: 22

    readonly property string markPath: kind === "exit" ? "M1 5H5V1M9 1V5H13M1 9H5V13M13 9H9V13"
        : kind === "close" ? "M3 3L11 11M11 3L3 11"
        : kind === "expand" ? "M3 5L7 9L11 5" : ""

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: area.containsMouse ? slot.theme.softHover : slot.theme.softClear
        Behavior on color { ColorAnimation { duration: 160 } }
    }
    Shape {
        anchors.centerIn: parent
        width: 14
        height: 14
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 2
            strokeColor: slot.tone
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: slot.markPath }
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: slot.clicked()
    }
}
