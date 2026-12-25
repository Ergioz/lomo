// 4-bar organic gradient waveform shared between the idle notch media slot
// and the expanded media panel.
import QtQuick

Row {
    id: wave

    required property var theme
    property bool playing: false
    property bool present: true
    property bool highlighted: false
    property bool compact: true

    spacing: compact ? 2.2 : 3

    readonly property var barSpecs: compact
        ? [
            { idleH: 4,   restH: 5,  minH: 3, maxH: 11, dur: 440, pos: 0.0 },
            { idleH: 7.5, restH: 10, minH: 4, maxH: 13, dur: 330, pos: 0.33 },
            { idleH: 5.5, restH: 7,  minH: 3, maxH: 12, dur: 510, pos: 0.66 },
            { idleH: 3.5, restH: 4,  minH: 3, maxH: 9,  dur: 380, pos: 1.0 }
        ]
        : [
            { idleH: 6,  restH: 6,  minH: 4, maxH: 15, dur: 440, pos: 0.0 },
            { idleH: 11, restH: 11, minH: 5, maxH: 20, dur: 330, pos: 0.33 },
            { idleH: 8,  restH: 8,  minH: 4, maxH: 17, dur: 510, pos: 0.66 },
            { idleH: 5,  restH: 5,  minH: 3, maxH: 13, dur: 390, pos: 1.0 }
        ]

    Repeater {
        model: wave.barSpecs
        delegate: Rectangle {
            id: bar
            required property var modelData
            readonly property color gradColor: wave.theme.mixColors(
                wave.theme.accent, wave.theme.secondary, modelData.pos)

            anchors.verticalCenter: parent.verticalCenter
            width: wave.compact ? 2.2 : 3
            radius: width / 2
            height: !wave.present ? modelData.idleH
                : wave.playing ? modelData.minH
                : Math.min(modelData.maxH, modelData.restH)
            color: wave.playing || (wave.compact && (wave.present || wave.highlighted))
                ? gradColor
                : (wave.compact ? wave.theme.fg : wave.theme.fgMuted)
            opacity: wave.playing ? (wave.compact ? 1.0 : 0.95)
                : wave.highlighted ? 0.95
                : wave.present ? (wave.compact ? 0.72 : 0.38)
                : 0.65

            Behavior on color { ColorAnimation { duration: 150 } }
            Behavior on opacity { NumberAnimation { duration: 150 } }

            SequentialAnimation on height {
                running: wave.playing && wave.visible
                loops: Animation.Infinite
                NumberAnimation {
                    to: bar.modelData.maxH
                    duration: bar.modelData.dur
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: bar.modelData.minH
                    duration: bar.modelData.dur
                    easing.type: Easing.InOutSine
                }
            }
        }
    }
}
