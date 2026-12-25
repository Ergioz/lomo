// Seek scrubber shared by notch panels (media position): elapsed time, a thin
// track that thickens on hover, focus or drag, and remaining time. The parent
// owns the playback state; this control only renders it and reports the
// pointer: `dragged` while pressing or moving, `released` on release.
import QtQuick
import "../../../uikit/qml"

Item {
    id: scrubber

    required property var theme
    // Displayed progress 0..1 and the displayed time in seconds (the panel
    // passes the dragged value while scrubbing so the labels follow the thumb).
    property real ratio: 0
    property real length: 0
    property real seconds: 0
    property bool canSeek: true
    property bool playing: false
    // Keyboard focus thickens the track like a hover.
    property bool focused: false
    // Disable the fill animation while dragging or waiting for a seek.
    property bool animateFill: true

    signal dragged(real ratio)
    signal released(real ratio)
    signal canceled()

    readonly property bool active: scrubMouse.containsMouse || scrubMouse.pressed || focused

    height: 22
    implicitHeight: 22

    // Keyboard focus cue (entry `interaction-states`): softHover + 2px left accent bar.
    Rectangle {
        visible: scrubber.focused
        anchors.fill: parent
        radius: 6
        color: theme.softHover
    }
    Rectangle {
        visible: scrubber.focused
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 12
        radius: 1
        color: theme.accent
    }

    Text {
        id: elapsedLabel
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        text: scrubber.length > 0 ? NotchFormat.mediaTime(scrubber.seconds) : "--:--"
        color: theme.fgMuted
        font.family: theme.uiFontFamily
        font.pixelSize: 10
        font.weight: Font.Medium
        font.features: ({ "tnum": 1 })
    }

    Item {
        id: scrubArea
        anchors.left: elapsedLabel.right
        anchors.leftMargin: 6
        anchors.right: remainingLabel.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        height: 18
        opacity: scrubber.canSeek ? 1.0 : 0.5

        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: scrubber.active ? 10 : 6
            radius: height / 2
            color: theme.softTrack

            Behavior on height {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * scrubber.ratio
                radius: height / 2
                color: theme.accent
                opacity: scrubber.playing || scrubber.active ? 1.0 : 0.6

                Behavior on width {
                    enabled: scrubber.animateFill
                    NumberAnimation { duration: 350; easing.type: Easing.Linear }
                }
            }
        }

        MouseArea {
            id: scrubMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: scrubber.canSeek
            cursorShape: scrubber.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor

            function ratioFor(mx) {
                return Math.min(1, Math.max(0, mx / Math.max(1, scrubArea.width)));
            }

            onPressed: mouse => scrubber.dragged(ratioFor(mouse.x))
            onPositionChanged: mouse => {
                if (pressed) scrubber.dragged(ratioFor(mouse.x));
            }
            onReleased: mouse => scrubber.released(ratioFor(mouse.x))
            onCanceled: scrubber.canceled()
        }
    }

    Text {
        id: remainingLabel
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        horizontalAlignment: Text.AlignRight
        text: scrubber.length > 0
            ? "-" + NotchFormat.mediaTime(Math.max(0, scrubber.length - scrubber.seconds))
            : "--:--"
        color: theme.fgMuted
        font.family: theme.uiFontFamily
        font.pixelSize: 10
        font.weight: Font.Medium
        font.features: ({ "tnum": 1 })
    }
}
