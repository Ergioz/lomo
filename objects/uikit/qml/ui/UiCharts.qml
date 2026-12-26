// The decided notch charts (entry `charts`) as a real component: flat `r4` bars (`gap: 3`, `softAccent` fill, `accent` highlight, no gridlines) paired with a `2px` `accent` line chart (`14%` flat fill, `1px` cursor + dot).
import QtQuick
import QtQuick.Shapes

Rectangle {
    id: charts

    required property var theme
    property var bars: [0.42, 0.78, 0.56, 0.92, 0.64, 0.48, 0.72]
    property var barLabels: ["M", "T", "W", "T", "F", "S", "S"]
    property int highlightIndex: 3
    property var lineValues: [0.22, 0.35, 0.30, 0.52, 0.68, 0.58, 0.74, 0.66, 0.80, 0.60, 0.45, 0.38]
    property int cursorIndex: 6
    property bool showBars: true
    property bool showLine: true

    implicitWidth: 284
    implicitHeight: col.implicitHeight + 16
    width: implicitWidth
    height: implicitHeight
    radius: 12
    color: theme.softCard

    Column {
        id: col
        x: 8
        y: 8
        width: parent.width - 16
        spacing: 12

        Column {
            visible: charts.showBars && charts.bars.length > 0
            width: parent.width
            spacing: 4

            Item {
                id: barPlot
                width: parent.width
                height: 48

                Row {
                    anchors.fill: parent
                    spacing: 3
                    Repeater {
                        model: charts.bars
                        delegate: Item {
                            required property real modelData
                            required property int index
                            width: (barPlot.width - Math.max(0, charts.bars.length - 1) * 3) / Math.max(1, charts.bars.length)
                            height: barPlot.height

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: Math.max(4, parent.height * Math.min(1, Math.max(0, modelData)))
                                radius: 4
                                color: index === charts.highlightIndex ? charts.theme.accent : charts.theme.softAccent
                            }
                        }
                    }
                }
            }

            Row {
                visible: charts.barLabels.length > 0
                width: parent.width
                Repeater {
                    model: charts.barLabels
                    Text {
                        required property string modelData
                        width: col.width / Math.max(1, charts.barLabels.length)
                        horizontalAlignment: Text.AlignHCenter
                        text: modelData
                        color: charts.theme.fgMuted
                        font.family: charts.theme.uiFontFamily
                        font.pixelSize: 9
                    }
                }
            }
        }

        Item {
            id: linePlot
            visible: charts.showLine && charts.lineValues.length > 1
            width: parent.width
            height: 42

            readonly property var pts: {
                var out = [];
                var n = charts.lineValues.length;
                for (var i = 0; i < n; i++) {
                    var px = n > 1 ? (i / (n - 1)) * width : 0;
                    var v = Math.min(1, Math.max(0, charts.lineValues[i]));
                    var py = height - 4 - v * (height - 8);
                    out.push(Qt.point(px, py));
                }
                return out;
            }
            readonly property int safeCursor: Math.min(Math.max(0, charts.cursorIndex), Math.max(0, pts.length - 1))

            Shape {
                anchors.fill: parent
                antialiasing: true
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeColor: "transparent"
                    fillColor: charts.theme.withAlpha(charts.theme.accent, 0.14)
                    PathPolyline {
                        path: linePlot.pts.length > 1 ? linePlot.pts.concat([
                            Qt.point(linePlot.width, linePlot.height),
                            Qt.point(0, linePlot.height)
                        ]) : []
                    }
                }

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: charts.theme.accent
                    strokeWidth: 2
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin
                    PathPolyline { path: linePlot.pts }
                }
            }

            Rectangle {
                visible: linePlot.pts.length > 0
                x: linePlot.pts[linePlot.safeCursor].x - 0.5
                y: 0
                width: 1
                height: linePlot.height
                color: charts.theme.accent
                opacity: 0.5
            }

            Rectangle {
                visible: linePlot.pts.length > 0
                x: linePlot.pts[linePlot.safeCursor].x - 5
                y: linePlot.pts[linePlot.safeCursor].y - 5
                width: 10
                height: 10
                radius: 5
                color: charts.theme.accent
                border.width: 2
                border.color: charts.theme.softCard
            }
        }
    }
}
