// The decided schedule bar (entry `schedule-bar`) as a real component: a read-only 24 hour bar from midnight to midnight, the window from `start` to `end` filled in accent, a 2px `fg` tick at the time `now`, hour labels under it.
import QtQuick

Item {
    id: bar

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // Minutes from midnight. An end before the start runs over midnight; start equal to end is the whole day.
    property int start: 0
    property int end: 0
    // The time of day to mark, in minutes from midnight; -1 for none. The owner keeps it current.
    property int now: -1

    // The window as [from, to] fractions of the day: two pieces when it runs over midnight.
    readonly property var pieces: end > start ? [[start / 1440, end / 1440]]
        : [[0, end / 1440], [start / 1440, 1]].filter(p => p[1] > p[0])

    implicitWidth: 280
    implicitHeight: 22
    opacity: enabled ? 1 : 0.5

    Rectangle {
        width: parent.width
        height: 6
        radius: 3
        color: bar.theme.trackFill(bar)
    }
    Repeater {
        model: bar.pieces
        Rectangle {
            required property var modelData
            x: modelData[0] * bar.width
            width: (modelData[1] - modelData[0]) * bar.width
            height: 6
            radius: 3
            color: bar.theme.accent
        }
    }
    Rectangle {
        visible: bar.now >= 0
        x: bar.now / 1440 * bar.width - 1
        y: -3
        width: 2
        height: 12
        radius: 1
        color: bar.theme.fg
    }
    Repeater {
        model: ["00", "06", "12", "18", "00"]
        Text {
            required property string modelData
            required property int index
            x: Math.min(bar.width - width, Math.max(0, index * bar.width / 4 - width / 2))
            y: 10
            text: modelData
            color: bar.theme.fgMuted
            font.family: bar.theme.uiFontFamily
            font.pixelSize: 10
            font.features: ({ "tnum": 1 })
        }
    }
}
