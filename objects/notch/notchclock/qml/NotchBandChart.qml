// Shared comparison bar chart: one bar per slot (hours of a day, days of a
// week) drawn against a baseline. The part a bar shares with the baseline is
// `softAccent`; what it has over the baseline is a solid `moreColor` band on
// top, what it lacks is a translucent `lessColor` ghost filling the gap.
// More can be good (focus: success) or bad (screen time: warning), so the
// owner picks the two colours. With `compare: false` the bars are plain.
// `focusBands` draws accent underlines in slot units, `selected` outlines one
// slot, `slotClicked(index)` reports clicks.
import QtQuick
import "../../../uikit/qml"

Item {
    id: chart

    required property var theme
    // Values per slot and the baseline's values, in any one unit.
    property var cur: []
    property var prev: []
    property bool compare: true
    property real chartHeight: 56
    property real gap: 3
    // Slot labels; 4 labels span the chart evenly, 7 are centred under bars.
    property var labels: []
    property int selected: -1
    property var focusBands: []
    property color moreColor: theme.warning
    property color lessColor: theme.success
    // Legend row under the labels: more / less / same, plus `legendNote`.
    property bool showLegend: false
    property string legendNote: ""
    // The tallest value maps to the full chart height.
    readonly property real peak: {
        let m = 0;
        for (let i = 0; i < cur.length; i++) m = Math.max(m, cur[i] || 0, compare ? (prev[i] || 0) : 0);
        return m > 0 ? m : 1;
    }
    readonly property int slots: cur.length
    readonly property int bandsHeight: focusBands.length > 0 ? 10 : 0

    signal slotClicked(int index)

    readonly property int legendHeight: showLegend ? 20 : 0
    implicitHeight: chartHeight + bandsHeight + (labels.length > 0 ? 14 : 0) + legendHeight
    height: implicitHeight

    Row {
        width: parent.width
        height: chart.chartHeight
        spacing: chart.gap

        Repeater {
            model: chart.slots

            Item {
                id: col
                required property int index
                readonly property real c: (chart.cur[index] || 0) / chart.peak * chart.chartHeight
                readonly property real p: chart.compare ? (chart.prev[index] || 0) / chart.peak * chart.chartHeight : c
                readonly property bool dim: chart.selected >= 0 && chart.selected !== index

                width: (chart.width - (chart.slots - 1) * chart.gap) / chart.slots
                height: chart.chartHeight
                opacity: dim ? 0.4 : 1

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: Math.max(2, Math.min(col.c, col.p))
                    radius: 4
                    color: chart.theme.softAccent
                }
                Rectangle {
                    visible: col.c > col.p + 0.5
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: col.p
                    width: parent.width
                    height: col.c - col.p
                    radius: 4
                    color: chart.moreColor
                }
                Rectangle {
                    visible: col.c < col.p - 0.5
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: col.c
                    width: parent.width
                    height: col.p - col.c
                    radius: 4
                    color: chart.theme.withAlpha(chart.lessColor, 0.45)
                }
                Rectangle {
                    visible: chart.selected === col.index
                    anchors.fill: parent
                    radius: 2
                    color: "transparent"
                    border.width: 1.5
                    border.color: chart.theme.accent
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: chart.slotClicked(col.index)
                }
            }
        }
    }

    Repeater {
        model: chart.focusBands
        Rectangle {
            required property var modelData
            x: chart.width / chart.slots * modelData[0]
            y: chart.chartHeight + 4
            width: Math.max(2, chart.width / chart.slots * (modelData[1] - modelData[0]))
            height: 4
            radius: 2
            color: chart.theme.accent
        }
    }

    Row {
        y: chart.chartHeight + chart.bandsHeight + 2
        width: parent.width
        visible: chart.labels.length > 0
        Repeater {
            model: chart.labels
            Text {
                required property string modelData
                width: chart.width / chart.labels.length
                horizontalAlignment: chart.labels.length === 7 ? Text.AlignHCenter : Text.AlignLeft
                text: modelData
                color: chart.theme.fgMuted
                font.family: chart.theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontMicro
            }
        }
    }

    Row {
        y: parent.height - 14
        visible: chart.showLegend
        spacing: 12
        Row {
            spacing: 4
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 2; color: chart.moreColor }
            Text { text: "more"; color: chart.theme.fgMuted; font.family: chart.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontMicro }
        }
        Row {
            spacing: 4
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 2; color: chart.theme.withAlpha(chart.lessColor, 0.45) }
            Text { text: "less"; color: chart.theme.fgMuted; font.family: chart.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontMicro }
        }
        Row {
            spacing: 4
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 2; color: chart.theme.softAccent }
            Text { text: "same"; color: chart.theme.fgMuted; font.family: chart.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontMicro }
        }
        Text { visible: chart.legendNote !== ""; text: chart.legendNote; color: chart.theme.fgMuted; font.family: chart.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontMicro }
    }
}
