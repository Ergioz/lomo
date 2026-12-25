// The artwork of the perimeter screen frame: a thin AMOLED bezel along all four
// edges with concave inner corners, connected to the notch's top ears. Split
// from `ScreenFrame.qml` (the click-through layer-shell window) so the UI kit
// gallery can draw the same frame inside its desktop preview.
import QtQuick
import QtQuick.Shapes

Item {
    id: frame

    property real thickness: 4
    property real cornerRadius: 12
    property color frameColor: "#000000"
    property bool overviewOpen: false

    Behavior on frameColor {
        ColorAnimation { duration: 240; easing.type: Easing.InOutQuad }
    }

    component CornerFillet: Shape {
        id: fillet
        property real r: frame.cornerRadius
        width: fillet.r
        height: fillet.r
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        // 1px overlap into the two adjacent edge bars avoids fractional-DPI
        // hairline seams without protruding into the screen interior.
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: frame.frameColor

            startX: -1
            startY: -1
            PathLine { x: fillet.r; y: -1 }
            PathLine { x: fillet.r; y: 0 }
            PathArc {
                x: 0
                y: fillet.r
                radiusX: fillet.r
                radiusY: fillet.r
                direction: PathArc.Counterclockwise
            }
            PathLine { x: -1; y: fillet.r }
            PathLine { x: -1; y: -1 }
        }
    }

    Item {
        anchors.fill: parent
        opacity: frame.overviewOpen ? 0 : 1
        Behavior on opacity {
            NumberAnimation { duration: 220; easing.type: Easing.OutQuad }
        }

        // Top edge (flows directly into the notch's concave top ears)
        Rectangle {
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            height: frame.thickness
            color: frame.frameColor
        }

        // Bottom edge
        Rectangle {
            anchors {
                bottom: parent.bottom
                left: parent.left
                right: parent.right
            }
            height: frame.thickness
            color: frame.frameColor
        }

        // Left edge
        Rectangle {
            anchors {
                top: parent.top
                bottom: parent.bottom
                left: parent.left
            }
            width: frame.thickness
            color: frame.frameColor
        }

        // Right edge
        Rectangle {
            anchors {
                top: parent.top
                bottom: parent.bottom
                right: parent.right
            }
            width: frame.thickness
            color: frame.frameColor
        }

        // Concave inner screen corners matching the notch ear radius
        CornerFillet {
            x: frame.thickness
            y: frame.thickness
            rotation: 0
        }

        CornerFillet {
            x: parent.width - frame.thickness - width
            y: frame.thickness
            rotation: 90
        }

        CornerFillet {
            x: parent.width - frame.thickness - width
            y: parent.height - frame.thickness - height
            rotation: 180
        }

        CornerFillet {
            x: frame.thickness
            y: parent.height - frame.thickness - height
            rotation: 270
        }
    }
}
