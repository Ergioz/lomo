// The decided slider (entry `slider`) as a real component: 26x26 r6 icon well with 16px `UiIcon`, label + tabular percentage readout, and a flat 10px capsule bar (`softTrack` + flat `accent` fill, no thumb).
import QtQuick

Item {
    id: slider

    required property var theme
    property string icon: "volume_up"
    property string label: ""
    property real value: 0.5
    property bool muted: false
    property bool canMute: false
    // A value in its own unit ("3800K"); "" shows the percentage.
    property string valueText: ""
    // Names of the two ends of a scale that a percentage cannot say (warm and daylight): both under the bar, row 42.
    property string minLabel: ""
    property string maxLabel: ""
    readonly property bool hasEnds: minLabel !== "" || maxLabel !== ""

    signal valueEdited(real newValue)
    signal iconClicked()

    readonly property real clamped: Math.min(1, Math.max(0, value))

    implicitWidth: 280
    implicitHeight: hasEnds ? 42 : 30
    height: implicitHeight
    opacity: enabled ? 1.0 : 0.5

    Rectangle {
        id: well
        x: 2
        width: 26
        height: 26
        radius: 6
        y: 2
        color: slider.muted ? slider.theme.softDanger
             : (iconMouse.containsMouse && slider.canMute ? slider.theme.softHover : slider.theme.softDeep)

        UiIcon {
            anchors.centerIn: parent
            theme: slider.theme
            name: slider.icon
            size: 16
            color: slider.muted ? slider.theme.danger : slider.theme.fgMuted
        }

        MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: slider.enabled && slider.canMute
            cursorShape: slider.canMute ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: slider.iconClicked()
        }
    }

    Item {
        anchors.left: well.right
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 4
        y: 1
        height: 28

        Repeater {
            model: slider.hasEnds ? [slider.minLabel, slider.maxLabel] : []
            Text {
                required property string modelData
                required property int index
                x: index === 0 ? 0 : parent.width - width
                y: 29
                text: modelData
                color: slider.theme.fgMuted
                font.family: slider.theme.uiFontFamily
                font.pixelSize: 10
            }
        }

        Item {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 12

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: slider.label
                color: slider.theme.fgMuted
                font.family: slider.theme.uiFontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }

            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: slider.muted ? "Muted" : slider.valueText !== "" ? slider.valueText : Math.round(slider.clamped * 100) + "%"
                color: slider.muted ? slider.theme.danger : slider.theme.fg
                font.family: slider.theme.uiFontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
            }
        }

        Item {
            id: trackHit
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 14

            Rectangle {
                id: trackBg
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 10
                radius: 5
                color: slider.theme.softTrack

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: slider.muted ? 0 : parent.width * slider.clamped
                    radius: 5
                    color: slider.theme.accent
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: slider.enabled
                cursorShape: Qt.PointingHandCursor
                function apply(mx) {
                    var next = Math.min(1, Math.max(0, mx / Math.max(1, trackBg.width)));
                    // The owner holds the value: assigning it here would break its binding.
                    slider.valueEdited(next);
                }
                onPressed: mouse => apply(mouse.x)
                onPositionChanged: mouse => {
                    if (pressed) apply(mouse.x);
                }
            }
        }
    }
}
