// The decided 4-bar waveform (entry `waveform`) as a real component: flat 3px capsule bars 3 apart, `accent` while playing (no gradient), `fgMuted` at 0.5 when paused. `compact` is the small one of the resting notch bar, which also turns accent while `highlighted` and draws short bars with nothing `present`.
import QtQuick

Row {
    id: wave

    required property var theme
    property bool playing: false
    property bool animate: false
    property bool compact: false
    property bool present: true
    property bool highlighted: false

    spacing: 3
    height: compact ? 14 : 20

    readonly property var barSpecs: compact
        ? [
            { playH: 5,  pauseH: 5,  idleH: 4,   minH: 3, maxH: 11, dur: 440 },
            { playH: 10, pauseH: 10, idleH: 7.5, minH: 4, maxH: 13, dur: 330 },
            { playH: 7,  pauseH: 7,  idleH: 5.5, minH: 3, maxH: 12, dur: 510 },
            { playH: 4,  pauseH: 4,  idleH: 3.5, minH: 3, maxH: 9,  dur: 380 }
        ]
        : [
            { playH: 10, pauseH: 6,  idleH: 6,  minH: 4, maxH: 15, dur: 440 },
            { playH: 18, pauseH: 11, idleH: 11, minH: 5, maxH: 20, dur: 330 },
            { playH: 14, pauseH: 8,  idleH: 8,  minH: 4, maxH: 17, dur: 510 },
            { playH: 8,  pauseH: 5,  idleH: 5,  minH: 3, maxH: 13, dur: 390 }
        ]

    Repeater {
        model: wave.barSpecs
        delegate: Rectangle {
            id: bar
            required property var modelData
            readonly property bool lit: wave.playing || wave.highlighted
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: !wave.present ? modelData.idleH : wave.playing ? modelData.playH : modelData.pauseH
            radius: 1.5
            color: lit ? wave.theme.accent : wave.theme.fgMuted
            opacity: lit ? 1.0 : 0.5

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on opacity { NumberAnimation { duration: 150 } }

            SequentialAnimation on height {
                running: wave.animate && wave.playing && wave.visible
                loops: Animation.Infinite
                NumberAnimation { to: bar.modelData.maxH; duration: bar.modelData.dur; easing.type: Easing.InOutSine }
                NumberAnimation { to: bar.modelData.minH; duration: bar.modelData.dur; easing.type: Easing.InOutSine }
            }
        }
    }
}
