// Chamfer Hex surface: 45-degree beveled polygon (QtQuick.Shapes CurveRenderer)
// with an optional accent hairline along the top chamfered span.
import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property real chamfer: 10
    property color fillColor: "transparent"
    property color borderColor: "#00000000"
    property real borderWidth: 1
    property bool showHairline: false
    property color hairlineColor: "#ffffff"
    property real hairlineHeight: 2

    readonly property real c: Math.min(chamfer, width / 2, height / 2)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        antialiasing: true

        ShapePath {
            fillColor: root.fillColor
            strokeColor: root.borderColor
            strokeWidth: root.borderWidth
            joinStyle: ShapePath.MiterJoin

            startX: root.c
            startY: 0.5
            PathLine { x: root.width - root.c; y: 0.5 }
            PathLine { x: root.width - 0.5; y: root.c }
            PathLine { x: root.width - 0.5; y: root.height - root.c }
            PathLine { x: root.width - root.c; y: root.height - 0.5 }
            PathLine { x: root.c; y: root.height - 0.5 }
            PathLine { x: 0.5; y: root.height - root.c }
            PathLine { x: 0.5; y: root.c }
            PathLine { x: root.c; y: 0.5 }
        }
    }

    // Accent hairline along top chamfered span
    Rectangle {
        visible: root.showHairline
        x: root.c + 6
        y: 1
        width: Math.max(0, root.width - (root.c + 6) * 2)
        height: root.hairlineHeight
        color: root.hairlineColor
        opacity: 0.92
    }
}
