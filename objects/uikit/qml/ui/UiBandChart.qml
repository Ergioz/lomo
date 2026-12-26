// The comparison bar chart (entry `band-chart`) as a real component: one column per slot against a baseline, the shared part softAccent, what is over it an `accent` band and what is missing a `fgMuted` one, each a 50 percent fill closed by a 2px line in the full colour (the colour says up or down, never good or bad), the column square on top and rounded at the bottom. A click chooses a slot.
import QtQuick
import ".."

Item {
    id: chart

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // Values per slot and the baseline's values, in any one unit.
    property var cur: []
    property var prev: []
    property bool compare: true
    property real chartHeight: 56
    // Slot labels; 7 are centred under their bars, any other number spans the chart evenly.
    property var labels: []
    property int selected: -1
    readonly property color moreColor: theme.accent
    readonly property color lessColor: theme.fgMuted
    property bool showLegend: false
    // What the baseline is called in the legend: "more than <versus>", "less".
    property string versus: ""

    readonly property int slots: cur.length
    readonly property real slot: (width - (slots - 1) * 3) / Math.max(1, slots)
    // The tallest value maps to the full chart height.
    readonly property real peak: {
        let m = 0;
        for (let i = 0; i < slots; i++) m = Math.max(m, cur[i] || 0, compare ? (prev[i] || 0) : 0);
        return m > 0 ? m : 1;
    }
    readonly property int plotHeight: chartHeight + (labels.length > 0 ? 16 : 0)

    signal slotClicked(int index)

    implicitWidth: 276
    implicitHeight: plotHeight + (showLegend ? 20 : 0)
    height: implicitHeight

    component Label: Text {
        color: chart.theme.fgMuted
        font.family: chart.theme.uiFontFamily
        font.pixelSize: NotchMetrics.fontMicro
    }

    component Key: Row {
        id: key
        property color tone
        property string name: ""
        spacing: 4
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 6
            height: 6
            radius: 3
            color: key.tone
        }
        Label { text: key.name }
    }

    Repeater {
        model: chart.slots
        Item {
            id: bar
            required property int index
            readonly property real c: (chart.cur[index] || 0) / chart.peak * chart.chartHeight
            readonly property real p: chart.compare ? (chart.prev[index] || 0) / chart.peak * chart.chartHeight : c
            readonly property bool more: c > p + 0.5
            readonly property bool less: c < p - 0.5
            readonly property real shared: Math.max(4, Math.min(c, p))
            x: index * (chart.slot + 3)
            width: chart.slot
            height: chart.chartHeight
            opacity: chart.selected >= 0 && chart.selected !== index ? 0.4 : 1

            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: bar.shared
                radius: 4
                topLeftRadius: 0
                topRightRadius: 0
                color: chart.theme.whiteInSection(chart) ? chart.theme.softAccentFill : chart.theme.softAccent
            }
            Rectangle {
                visible: bar.more || bar.less
                anchors.bottom: parent.bottom
                anchors.bottomMargin: bar.shared
                width: parent.width
                height: Math.max(2, Math.max(bar.c, bar.p) - bar.shared)
                readonly property color tone: bar.more ? chart.moreColor : chart.lessColor
                color: chart.theme.withAlpha(tone, 0.5)

                Rectangle {
                    width: parent.width
                    height: 2
                    color: parent.tone
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: chart.slotClicked(bar.index)
            }
        }
    }


    Row {
        y: chart.plotHeight - 12
        width: parent.width
        visible: chart.labels.length > 0
        Repeater {
            model: chart.labels
            Label {
                required property string modelData
                width: chart.width / chart.labels.length
                horizontalAlignment: chart.labels.length === 7 ? Text.AlignHCenter : Text.AlignLeft
                text: modelData
            }
        }
    }

    Row {
        y: chart.plotHeight + 8
        visible: chart.showLegend
        spacing: 12
        Key { tone: chart.moreColor; name: "more than " + chart.versus }
        Key { tone: chart.lessColor; name: "less" }
    }
}
