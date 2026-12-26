// The decided session indicator (entry `session-dots`) as a real component: one 4px dot per session of a cycle, done in accent, to come in `theme.trackFill`, the one in progress a 12px accent capsule, 6 apart.
import QtQuick

Row {
    id: dots

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property int total: 4
    property int done: 0
    // A session is in progress: the one after the done ones.
    property bool running: false

    spacing: 6

    Repeater {
        model: dots.total
        Rectangle {
            required property int index
            readonly property bool now: dots.running && index === dots.done
            width: now ? 12 : 4
            height: 4
            radius: 2
            color: index < dots.done || now ? dots.theme.accent : dots.theme.trackFill(dots)
        }
    }
}
