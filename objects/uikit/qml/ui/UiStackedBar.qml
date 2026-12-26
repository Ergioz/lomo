// The decided stacked bar (entry `stacked-bar`) as a real component: a row of separate pills 6 high (radius 3), 3 px apart on the card with nothing under them, one per item, coloured in the order of the data with the four series tokens (the accent's hue turned by 0, 90, 180 and 270 degrees), and a legend of 6px dots below, two columns, each naming its segment and its size. A segment with `free: true` is the unused part of the whole: a `softTrack` pill and a `softTrack` dot.
import QtQuick

Column {
    id: bar

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // [{ name, size, frac, free }]: `frac` is the share of the whole track (0 to 1); the data are in the order they are drawn (at most four coloured ones).
    property var segments: []
    property int columns: 2

    width: parent ? parent.width : 240
    spacing: 8

    function colorOf(i) {
        return [theme.series1, theme.series2, theme.series3, theme.series4][i % 4];
    }
    // The index among the coloured (not free) segments, so that a free one does not use a colour.
    function colourIndex(i) {
        let n = 0;
        for (let k = 0; k < i; k++) if (!segments[k].free) n++;
        return n;
    }

    Rectangle {
        id: track
        width: parent.width
        height: 6
        radius: 3
        color: "transparent"
        clip: true
        Row {
            spacing: 3
            Repeater {
                model: bar.segments
                Rectangle {
                    required property var modelData
                    required property int index
                    height: 6
                    radius: 3
                    width: Math.max(4, track.width * modelData.frac - 3)
                    color: modelData.free ? bar.theme.trackFill(bar) : bar.colorOf(bar.colourIndex(index))
                    Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                }
            }
        }
    }

    Grid {
        width: parent.width
        columns: bar.columns
        columnSpacing: 12
        rowSpacing: 4
        Repeater {
            model: bar.segments
            Item {
                required property var modelData
                required property int index
                width: Math.floor((bar.width - (bar.columns - 1) * 12) / bar.columns)
                height: 14
                Rectangle {
                    id: dot
                    anchors.verticalCenter: parent.verticalCenter
                    width: 6
                    height: 6
                    radius: 3
                    color: modelData.free ? bar.theme.trackFill(bar) : bar.colorOf(bar.colourIndex(index))
                }
                Text {
                    anchors.left: dot.right
                    anchors.leftMargin: 4
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.size ? modelData.name + " · " + modelData.size : modelData.name
                    elide: Text.ElideRight
                    color: bar.theme.fgMuted
                    font.family: bar.theme.uiFontFamily
                    font.pixelSize: 10
                }
            }
        }
    }
}
