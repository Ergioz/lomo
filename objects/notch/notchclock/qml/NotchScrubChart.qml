// Shared scrubbable line chart (weather 24h charts). One series, a filled
// curve, a vertical cursor with a dot, and a row of axis labels. Hover or
// drag moves the cursor and emits `indexMoved`; the owner keeps `index` and
// derives readouts (values, tiles) from it, so the whole panel follows.
//
// The owner passes `values` (array of numbers) and the value range; the
// chart never scrolls, it always shows every value across its width.
import QtQuick
import QtQuick.Shapes
import "../../../uikit/qml"

Item {
    id: chart

    required property var theme
    property var values: []
    property real minValue: 0
    property real maxValue: 1
    property int index: 0
    property real plotHeight: 44
    // Labels under the plot, each `{ index, text }`, centred under that value.
    property var axisLabels: []
    property bool interactive: true
    // The surface the chart is drawn on: the colour of the cursor dot's halo.
    property color halo: theme.softCard

    signal indexMoved(int newIndex)

    readonly property int count: values ? values.length : 0
    readonly property real padX: 12
    readonly property real plotWidth: Math.max(1, width - 2 * padX)
    readonly property real plotTop: 6
    readonly property var points: {
        const out = [];
        const span = Math.max(0.0001, maxValue - minValue);
        for (let i = 0; i < count; i++) {
            const t = count > 1 ? i / (count - 1) : 0;
            const v = Math.min(maxValue, Math.max(minValue, values[i]));
            out.push(Qt.point(padX + t * plotWidth, plotTop + plotHeight - (v - minValue) / span * plotHeight));
        }
        return out;
    }
    readonly property var cursorPoint: points.length > 0
        ? points[Math.min(points.length - 1, Math.max(0, index))] : Qt.point(padX, plotTop + plotHeight)

    implicitHeight: plotTop + plotHeight + 8 + (axisLabels.length > 0 ? 12 : 0)

    Shape {
        anchors.fill: parent
        visible: chart.points.length > 1
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            fillColor: chart.theme.withAlpha(chart.theme.accent, 0.14)
            PathPolyline {
                path: chart.points.length > 1
                    ? chart.points.concat([
                        Qt.point(chart.points[chart.points.length - 1].x, chart.plotTop + chart.plotHeight),
                        Qt.point(chart.padX, chart.plotTop + chart.plotHeight)
                    ])
                    : []
            }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: chart.theme.accent
            strokeWidth: 2
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: chart.points.length > 1 ? chart.points : [] }
        }
    }

    // Cursor line and dot.
    Rectangle {
        visible: chart.points.length > 0
        x: chart.cursorPoint.x - 0.5
        y: chart.plotTop - 4
        width: 1
        height: chart.plotHeight + 8
        color: chart.theme.withAlpha(chart.theme.fg, 0.35)
    }
    Rectangle {
        visible: chart.points.length > 0
        x: chart.cursorPoint.x - 5
        y: chart.cursorPoint.y - 5
        width: 10
        height: 10
        radius: 5
        color: chart.theme.accent
        border.width: 2
        border.color: chart.halo
    }

    Repeater {
        model: chart.axisLabels
        Text {
            required property var modelData
            width: 44
            horizontalAlignment: Text.AlignHCenter
            x: Math.max(0, Math.min(chart.width - width,
                chart.padX + (chart.count > 1 ? modelData.index / (chart.count - 1) : 0) * chart.plotWidth - width / 2))
            y: chart.plotTop + chart.plotHeight + 8
            text: modelData.text
            color: chart.theme.fgMuted
            font.family: chart.theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontMicro
        }
    }

    MouseArea {
        enabled: chart.interactive && chart.count > 1
        x: 0
        y: 0
        width: chart.width
        height: chart.plotTop + chart.plotHeight + 8
        hoverEnabled: true
        cursorShape: Qt.SizeHorCursor
        function move(mx) {
            const i = Math.round((mx - chart.padX) / chart.plotWidth * (chart.count - 1));
            chart.indexMoved(Math.max(0, Math.min(chart.count - 1, i)));
        }
        onPositionChanged: mouse => move(mouse.x)
        onPressed: mouse => move(mouse.x)
    }
}
