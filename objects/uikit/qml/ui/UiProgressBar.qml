// The decided inline linear progress bar (entry `progress-bar`) as a real component: 6px tall, radius 3, `theme.trackFill` background (`softTrack`, white in a light section), flat fill matching `UiRingGauge` stroke and semantic thresholds (<70% accent, >=70% warning, >=85% danger).
import QtQuick

Rectangle {
    id: bar

    required property var theme
    // Value from 0 to 100.
    property real percent: 0
    // When true, applies UiRingGauge semantic thresholds (<70 accent, >=70 warning, >=85 danger).
    property bool semantic: true
    // Explicit override color when semantic is false.
    property color fillColor: theme.accent

    readonly property real clamped: Math.min(100, Math.max(0, percent))
    readonly property color resolvedColor: !semantic ? fillColor
        : clamped >= 85 ? theme.danger
        : clamped >= 70 ? theme.warning
        : theme.accent

    implicitWidth: 160
    implicitHeight: 6
    height: 6
    radius: 3
    color: theme.trackFill(bar)

    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: parent.width * bar.clamped / 100
        radius: 3
        color: bar.resolvedColor

        Behavior on width {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }
    }
}
