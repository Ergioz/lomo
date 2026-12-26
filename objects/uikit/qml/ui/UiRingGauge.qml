// The decided circular ring gauge (entry `ring-gauge`) as a real component: 52px diameter, 6px stroke (`spacing` step 6, matching `UiScrubber` rest), a `theme.trackFill` track (`softTrack`, white in a light section), round caps, semantic `accent`/`warning`/`danger`, and tabular 12px bold center label.
import QtQuick
import QtQuick.Shapes

Item {
    id: gauge

    required property var theme
    property real percent: 0
    property bool available: true
    property real strokeWidth: 6
    property real diameter: 52
    property bool plain: false
    property color tint: theme.accent
    property string label: ""
    property int labelSize: 12

    readonly property real clamped: available ? Math.min(100, Math.max(0, percent)) : 0
    readonly property real radius: (diameter - strokeWidth) / 2
    readonly property real targetSweep: clamped * 3.6
    property real animSweep: targetSweep

    implicitWidth: diameter
    implicitHeight: diameter
    width: diameter
    height: diameter

    Behavior on animSweep {
        NumberAnimation { duration: 360; easing.type: Easing.OutCubic }
    }

    Shape {
        anchors.fill: parent
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            fillColor: "transparent"
            strokeColor: gauge.theme.trackFill(gauge)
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

        ShapePath {
            fillColor: "transparent"
            strokeColor: gauge.animSweep > 0.5
                ? (gauge.plain ? gauge.tint
                    : gauge.clamped >= 85 ? gauge.theme.danger
                    : gauge.clamped >= 70 ? gauge.theme.warning
                    : gauge.theme.accent)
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
        color: gauge.available ? gauge.theme.fg : gauge.theme.fgMuted
        font.family: gauge.theme.uiFontFamily
        font.pixelSize: gauge.labelSize
        font.weight: Font.Bold
        font.features: ({ "tnum": 1 })
    }
}
