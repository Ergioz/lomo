// The decided media scrubber (entry `scrubber`) as a real component: tabular timestamps flanking a flat `softTrack` + `accent` capsule bar that is 6px at rest and expands to 10px (matching `UiSlider`) on hover/drag. No gradient, no thumb. The owner holds `ratio` and the two times; paused it is dimmed, and the keys add the tone and the 2px accent bar.
import QtQuick

Item {
    id: scrubber

    required property var theme
    property real ratio: 0.35
    property string leftTime: "0:00"
    property string rightTime: "-0:00"
    property bool canSeek: true
    property bool previewActive: false

    signal dragged(real ratio)
    signal released(real ratio)
    signal canceled()

    property bool playing: true
    // The keys are on the scrubber.
    property bool focused: false
    // False while dragging or waiting for a seek.
    property bool animateFill: true

    readonly property bool isActive: previewActive || focused || (canSeek && (scrubMouse.containsMouse || scrubMouse.pressed))
    readonly property real clamped: Math.min(1, Math.max(0, ratio))

    implicitWidth: 276
    implicitHeight: 22
    height: 22

    Rectangle {
        visible: scrubber.focused
        anchors.fill: parent
        radius: 6
        color: scrubber.theme.softHover
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 12
            radius: 1
            color: scrubber.theme.accent
        }
    }

    Text {
        id: lLbl
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 34
        text: scrubber.leftTime
        color: scrubber.theme.fgMuted
        font.family: scrubber.theme.uiFontFamily
        font.pixelSize: 10
        font.weight: Font.Medium
        font.features: ({ "tnum": 1 })
    }

    Text {
        id: rLbl
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 38
        horizontalAlignment: Text.AlignRight
        text: scrubber.rightTime
        color: scrubber.theme.fgMuted
        font.family: scrubber.theme.uiFontFamily
        font.pixelSize: 10
        font.weight: Font.Medium
        font.features: ({ "tnum": 1 })
    }

    Item {
        id: area
        anchors.left: lLbl.right
        anchors.leftMargin: 6
        anchors.right: rLbl.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        height: 18
        opacity: scrubber.canSeek ? 1.0 : 0.5

        Rectangle {
            id: trackBg
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: scrubber.isActive ? 10 : 6
            radius: height / 2
            color: scrubber.theme.trackFill(scrubber)

            Behavior on height {
                NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
            }

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * scrubber.clamped
                radius: height / 2
                color: scrubber.theme.accent
                opacity: scrubber.playing || scrubber.isActive ? 1.0 : 0.6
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

            function apply(mx) {
                scrubber.dragged(Math.min(1, Math.max(0, mx / Math.max(1, area.width))));
            }

            onPressed: mouse => apply(mouse.x)
            onPositionChanged: mouse => {
                if (pressed) apply(mouse.x);
            }
            onReleased: mouse => scrubber.released(Math.min(1, Math.max(0, mouse.x / Math.max(1, area.width))))
            onCanceled: scrubber.canceled()
        }
    }
}
