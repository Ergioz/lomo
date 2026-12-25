// PROTOTYPE (design-language round 3): reusable surface that renders a
// rounded rectangle through MultiEffect (QtQuick.Effects) so each design
// language can attach a real blurred drop shadow instead of the old
// offset-rectangle fake. The Rectangle shape stays `visible: false` and is
// grabbed as the MultiEffect source (the documented way to avoid double
// rendering); the MultiEffect item draws shape + shadow, and callers put
// their content on top as regular children of this item.
import QtQuick
import QtQuick.Effects

Item {
    id: root

    property color fill: "transparent"
    property real radius: 0
    property real borderWidth: 0
    property color borderColor: "transparent"
    property bool shadow: false
    property color shadowColor: "#80000000"
    property real shadowBlur: 0.6
    property real shadowOpacity: 1.0
    property real shadowOffsetY: 3

    // Space reserved around the surface for the shadow blur. 0 when the
    // language has no shadow, so the effect item matches the item bounds.
    readonly property real pad: shadow ? 12 : 0

    // Geometry source for the effect: drawn at (pad, pad) so that with the
    // effect item positioned at (-pad, -pad) the surface lands exactly on
    // this item's own 0..width / 0..height box (which is also what the
    // wl_region blur plumbing in shell.qml sees).
    Rectangle {
        id: shape
        visible: false
        x: root.pad
        y: root.pad
        width: root.width
        height: root.height
        radius: root.radius
        color: root.fill
        border.width: root.borderWidth
        border.color: root.borderColor
    }

    MultiEffect {
        source: shape
        autoPaddingEnabled: false
        paddingRect: Qt.rect(root.pad, root.pad, root.pad, root.pad)
        x: -root.pad
        y: -root.pad
        width: root.width + 2 * root.pad
        height: root.height + 2 * root.pad
        shadowEnabled: root.shadow
        shadowColor: root.shadowColor
        shadowBlur: root.shadowBlur
        shadowOpacity: root.shadowOpacity
        shadowVerticalOffset: root.shadowOffsetY
    }
}
