// The decided day temperature range bar (entry `range-bar`) as a real component: a 6 high `theme.trackFill` track (`softTrack`, white in a light section) over the week's range with one flat colour per day, and a dot for the temperature now.
import QtQuick

Rectangle {
    id: bar

    required property var theme
    // The day's ends and the week's, in degrees Celsius.
    property real min: 0
    property real max: 0
    property real weekMin: 0
    property real weekMax: 1
    // The temperature now: set on today's row only.
    property real now: NaN

    readonly property real span: Math.max(1, weekMax - weekMin)

    implicitWidth: 110
    implicitHeight: 6
    width: 110
    height: 6
    radius: 3
    color: theme.trackFill(bar)

    Rectangle {
        x: (bar.min - bar.weekMin) / bar.span * bar.width
        width: Math.max(6, (bar.max - bar.min) / bar.span * bar.width)
        height: 6
        radius: 3
        color: bar.theme.temperatureColor((bar.min + bar.max) / 2)
    }

    Rectangle {
        visible: !isNaN(bar.now)
        x: Math.min(1, Math.max(0, (bar.now - bar.weekMin) / bar.span)) * bar.width - 5
        y: -2
        width: 10
        height: 10
        radius: 5
        color: bar.theme.fg
        border.width: 2
        border.color: bar.theme.softCard
    }
}
