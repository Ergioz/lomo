// The decided media scrubber (entry `scrubber`) as a real component: tabular timestamps flanking a flat `softTrack` + `accent` capsule bar that is 6px at rest and expands to 10px (matching `UiSlider`) on hover/drag. No gradient, no thumb.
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

    readonly property bool isActive: previewActive || (canSeek && (scrubMouse.containsMouse || scrubMouse.pressed))
    readonly property real clamped: Math.min(1, Math.max(0, ratio))

    implicitWidth: 276
    implicitHeight: 22
    height: 22
    opacity: canSeek ? 1.0 : 0.5

    Text {
        id: lLbl
        anchors.left: parent.left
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

        Rectangle {
            id: trackBg
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: scrubber.isActive ? 10 : 6
            radius: height / 2
            color: scrubber.theme.softTrack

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
            }
        }

        MouseArea {
            id: scrubMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: scrubber.canSeek
            cursorShape: scrubber.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor

            function apply(mx) {
                var r = Math.min(1, Math.max(0, mx / Math.max(1, area.width)));
                scrubber.ratio = r;
                scrubber.dragged(r);
            }

            onPressed: mouse => apply(mouse.x)
            onPositionChanged: mouse => {
                if (pressed) apply(mouse.x);
            }
            onReleased: mouse => scrubber.released(Math.min(1, Math.max(0, mouse.x / Math.max(1, area.width))))
        }
    }
}
