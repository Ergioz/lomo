// A corner of one nest (an outer shape, a padding, an inner shape) magnified, so the gap between the two outlines can be judged by eye, with the numbers under it:
// the gap at the sides is the padding; at the corner it is larger or smaller unless the inner radius is concentric (outer - padding). Used by the prototypes.
import QtQuick

Column {
    id: zoom

    property var theme
    property string label: ""
    property real outer: 16      // outer radius
    property real pad: 8         // padding between the two outlines
    property real inner: 10      // inner radius
    readonly property real k: 2.6

    // Gap measured on the diagonal, as a multiple of the side gap (1.0 = concentric).
    readonly property real ratio: (pad * Math.SQRT2 + (inner - outer) * (Math.SQRT2 - 1)) / pad
    readonly property real ideal: Math.max(0, outer - pad)

    spacing: 4

    Item {
        width: 112
        height: 58
        clip: true
        Rectangle {
            width: 400
            height: 400
            radius: zoom.outer * zoom.k
            color: zoom.theme.softAccentFill
        }
        Rectangle {
            x: zoom.pad * zoom.k
            y: zoom.pad * zoom.k
            width: 400
            height: 400
            radius: zoom.inner * zoom.k
            color: zoom.theme.bg
        }
    }
    Text {
        text: zoom.label
        color: zoom.theme.fg
        font.family: zoom.theme.uiFontFamily
        font.pixelSize: 10
        font.weight: Font.Bold
    }
    Text {
        width: 112
        text: "r " + zoom.outer + " > " + zoom.inner + ", pad " + zoom.pad + "\ncorner gap x" + zoom.ratio.toFixed(2) + "\nconcentric r " + zoom.ideal
        color: Math.abs(zoom.ratio - 1) < 0.08 ? zoom.theme.accent : zoom.theme.fgMuted
        font.family: zoom.theme.uiFontFamily
        font.pixelSize: 9
        lineHeight: 1.15
    }
}
