// A notch-shaped surface hanging from a screen's top edge: a body with rounded bottom corners
// between two concave ears, the notch's surface, and the workspace strip's gradient bar along
// the bottom. Children go in a row inside the body (strip slots, text); the surface sizes
// itself around them. Same geometry as `Island.qml` at rest (`targetEarRadius` 12,
// `targetBottomRadius` 16), and the same ear path as its `EarFillet`: change one, change the
// other.
import QtQuick
import QtQuick.Shapes

Item {
    id: hang

    required property var theme
    default property alias content: row.data

    readonly property real earRadius: 12
    readonly property real bottomRadius: 16
    // Air between the ears and the content, and the bar's inset.
    readonly property real sideInset: 14
    readonly property real restHeight: 38
    // The bar sits this far above the bottom edge.
    readonly property real barLift: 9

    width: row.implicitWidth + 2 * (earRadius + sideInset)
    height: restHeight

    Item {
        x: hang.earRadius
        width: parent.width - 2 * hang.earRadius
        height: parent.height
        clip: true
        Rectangle {
            y: -hang.bottomRadius
            width: parent.width
            height: parent.height + hang.bottomRadius
            radius: hang.bottomRadius
            color: hang.theme.bg
        }
    }
    Ear { x: 0 }
    Ear { x: hang.width; mirrored: true }

    Row {
        id: row
        x: hang.earRadius + hang.sideInset
        y: 6
        spacing: 4
    }

    Rectangle {
        x: hang.earRadius + hang.sideInset
        y: hang.height - hang.barLift
        width: hang.width - 2 * (hang.earRadius + hang.sideInset)
        height: 3
        radius: 1.5
        color: hang.theme.accent
    }

    component Ear: Shape {
        id: ear
        property bool mirrored: false
        readonly property real k: hang.earRadius / 16
        width: 16
        height: 16
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { xScale: ear.mirrored ? -ear.k : ear.k; yScale: ear.k }
        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: hang.theme.bg
            startX: 0
            startY: 0
            PathArc { x: 16; y: 16; radiusX: 16; radiusY: 16; direction: PathArc.Clockwise }
            PathLine { x: 17.5; y: 16 }
            PathLine { x: 17.5; y: -1 }
            PathLine { x: 0; y: -1 }
            PathLine { x: 0; y: 0 }
        }
    }
}
