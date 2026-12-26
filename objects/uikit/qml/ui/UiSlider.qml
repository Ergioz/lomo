// The decided slider (entry `slider`) as a real component: 26x26 r6 icon well with 16px `UiIcon`, label + tabular percentage readout, and a flat 10px capsule bar (`theme.trackFill` + flat `accent` fill, no thumb), with an optional device link after the label and the keyboard bar.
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

    // What the slider drives (an audio device), after the label behind a dot; a clickable one opens its picker.
    property string detailText: ""
    property bool detailClickable: false
    // The row holds the keyboard: the 2px accent bar on the left, outside the row.
    property bool highlighted: false

    signal valueEdited(real newValue)
    signal iconClicked()
    signal detailClicked()

    readonly property real clamped: Math.min(1, Math.max(0, value))

    implicitWidth: 280
    implicitHeight: hasEnds ? 42 : 30
    height: implicitHeight
    opacity: enabled ? 1.0 : 0.5

    Rectangle {
        visible: slider.highlighted
        x: -7
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 14
        radius: 1
        color: slider.theme.accent
    }

    Rectangle {
        id: well
        scale: iconMouse.pressed ? 0.98 : 1.0
        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        x: 2
        width: 26
        height: 26
        radius: 6
        y: 2
        color: slider.muted ? slider.theme.softDanger
             : (iconMouse.containsMouse && slider.canMute ? slider.theme.hoverFill(slider) : slider.theme.controlFill(slider))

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

        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            visible: iconMouse.pressed
            color: Qt.rgba(slider.theme.fg.r, slider.theme.fg.g, slider.theme.fg.b, 0.10)
        }

        Timer {
            id: tipDelay
            interval: 500
            running: iconMouse.containsMouse && slider.canMute
        }
        UiTooltip {
            theme: slider.theme
            shown: iconMouse.containsMouse && slider.canMute && !tipDelay.running
            label: slider.muted ? "Unmute" : "Mute"
            anchorW: well.width
            anchorH: well.height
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
                id: mainLabel
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: slider.label
                color: slider.theme.fgMuted
                font.family: slider.theme.uiFontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }

            Item {
                id: detail
                visible: slider.detailText !== ""
                readonly property color tone: detailMouse.containsMouse ? slider.theme.fg : slider.theme.accent
                readonly property real chevronRoom: slider.detailClickable ? 16 : 0
                anchors.left: mainLabel.right
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(dot.implicitWidth + 4 + detailLabel.implicitWidth + chevronRoom,
                    parent.width - mainLabel.implicitWidth - readout.implicitWidth - 12)
                height: 16

                Text {
                    id: dot
                    anchors.verticalCenter: parent.verticalCenter
                    text: "·"
                    color: slider.theme.fgMuted
                    font.family: slider.theme.uiFontFamily
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
                Text {
                    id: detailLabel
                    anchors.left: dot.right
                    anchors.leftMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, detail.width - dot.implicitWidth - 4 - detail.chevronRoom)
                    text: slider.detailText
                    color: detail.tone
                    elide: Text.ElideRight
                    font.family: slider.theme.uiFontFamily
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                }
                UiIcon {
                    visible: slider.detailClickable
                    anchors.left: detailLabel.right
                    anchors.verticalCenter: parent.verticalCenter
                    theme: slider.theme
                    name: "chevron_right"
                    color: detail.tone
                    opacity: detailMouse.containsMouse || slider.highlighted ? 1.0 : 0.55
                    Behavior on opacity { NumberAnimation { duration: 130 } }
                }
                MouseArea {
                    id: detailMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: slider.enabled && slider.detailClickable
                    cursorShape: slider.detailClickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: slider.detailClicked()
                }
            }

            Text {
                id: readout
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
                color: slider.theme.trackFill(slider)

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
