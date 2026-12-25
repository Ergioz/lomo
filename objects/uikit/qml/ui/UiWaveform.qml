// The decided 4-bar waveform (entry `waveform`) as a real component: flat `accent` 3px capsule bars (gap 3, no gradient) while playing, `fgMuted` at 0.5 opacity when paused.
import QtQuick

Row {
    id: wave

    required property var theme
    property bool playing: false
    property bool animate: false

    spacing: 3
    height: 20

    readonly property var barSpecs: [
        { playH: 10, pauseH: 6,  minH: 4, maxH: 15, dur: 440 },
        { playH: 18, pauseH: 11, minH: 5, maxH: 20, dur: 330 },
        { playH: 14, pauseH: 8,  minH: 4, maxH: 17, dur: 510 },
        { playH: 8,  pauseH: 5,  minH: 3, maxH: 13, dur: 390 }
    ]

    Repeater {
        model: wave.barSpecs
        delegate: Rectangle {
            id: bar
            required property var modelData
            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: wave.playing ? modelData.playH : modelData.pauseH
            radius: 1.5
            color: wave.playing ? wave.theme.accent : wave.theme.fgMuted
            opacity: wave.playing ? 1.0 : 0.5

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
