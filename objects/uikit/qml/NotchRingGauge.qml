// Reusable circular ring gauge: Monitor telemetry (CPU, GPU) and the Focus
// countdown. Renders a full background ring and an animated sweep arc via
// QtQuick.Shapes with centered text. `plain` turns off the warning colours
// and the percent text: the ring is `tint`-coloured and shows `label`.
import QtQuick
import QtQuick.Shapes

Item {
    id: gauge

    required property var theme
    // Value in [0, 100]; ignored when `available` is false.
    property real percent: 0
    property bool available: true
    property real strokeWidth: 5
    property real diameter: 52
    // Countdown mode: no percent, no warning colours.
    property bool plain: false
    property color tint: theme.accent
    property string label: ""
    property int labelSize: 12

    width: diameter
    height: diameter

    readonly property real clamped: available ? Math.min(100, Math.max(0, percent)) : 0
    readonly property real radius: (diameter - strokeWidth) / 2
    readonly property real targetSweep: clamped * 3.6
    property real animSweep: targetSweep

    Behavior on animSweep {
        NumberAnimation { duration: 360; easing.type: Easing.OutCubic }
    }

    Shape {
        anchors.fill: parent
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        // Track ring
        ShapePath {
            fillColor: "transparent"
            strokeColor: theme.softTrack
            strokeWidth: gauge.strokeWidth
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: gauge.diameter / 2
                centerY: gauge.diameter / 2
                radiusX: gauge.radius
                radiusY: gauge.radius
                startAngle: 0
                sweepAngle: 360
            }
        }

        // Active sweep arc
        ShapePath {
            fillColor: "transparent"
            strokeColor: gauge.animSweep > 0.5
                ? (gauge.plain ? gauge.tint : gauge.clamped >= 85 ? theme.danger
                    : gauge.clamped >= 70 ? theme.warning
                    : theme.accent)
                : "transparent"
            strokeWidth: gauge.strokeWidth
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: gauge.diameter / 2
                centerY: gauge.diameter / 2
                radiusX: gauge.radius
                radiusY: gauge.radius
                startAngle: -90
                sweepAngle: gauge.animSweep
            }
        }
    }

    Text {
        anchors.centerIn: parent
        text: gauge.plain ? gauge.label : (gauge.available ? Math.round(gauge.clamped) + "%" : "—")
        color: gauge.available ? theme.fg : theme.fgMuted
        font.family: theme.uiFontFamily
        font.pixelSize: gauge.labelSize
        font.weight: Font.Bold
    }
}
