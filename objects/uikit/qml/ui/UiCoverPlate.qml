// The decided text surface over a cover (entry `cover-plate`) as a real component: an opaque `softCard` plate (`r4`) with title and detail and the waveform beside them, so they read the same on any photo; a title too wide scrolls once, then elides. No gradient, no translucency.
import QtQuick
import ".."

Rectangle {
    id: plate

    required property var theme
    property string title: ""
    property string detail: ""
    // The widest the plate may be: the owner passes the cover's width minus the 6 inset on both sides.
    property real maxWidth: 336
    property bool showWave: true
    property bool playing: false
    property bool animate: false

    readonly property real textWidth: Math.ceil(Math.max(titleText.implicitWidth, detailText.implicitWidth))
    readonly property real trailingSpace: showWave ? wave.width + 12 : 0
    readonly property real overflow: Math.max(0, Math.ceil(titleText.implicitWidth - titleArea.width))
    // One pass travels the title and the 24 that separate it from its second copy.
    readonly property real travel: titleText.implicitWidth + 24
    readonly property real pxPerSecond: 30
    property real offset: 0
    property bool moving: false

    width: Math.min(maxWidth, textWidth + 24 + trailingSpace)
    height: col.height + 12
    implicitWidth: width
    implicitHeight: height
    radius: 4
    color: theme.softCard

    // One pass of the title, if it does not fit: when it appears, and again on the pointer over the plate.
    // The keys are on the control the plate belongs to: arriving there scrolls a long title again, as the pointer does.
    property bool keyed: false
    onKeyedChanged: if (keyed && !run.running) replay()
    function replay() {
        run.stop();
        offset = 0;
        moving = false;
        if (overflow > 0 && visible) run.start();
    }
    onOverflowChanged: Qt.callLater(replay)
    onTitleChanged: Qt.callLater(replay)
    onVisibleChanged: Qt.callLater(replay)
    Component.onCompleted: Qt.callLater(replay)

    HoverHandler {
        onHoveredChanged: if (hovered && !run.running) plate.replay()
    }

    SequentialAnimation {
        id: run
        PauseAnimation { duration: 1200 }
        ScriptAction { script: plate.moving = true }
        NumberAnimation { target: plate; property: "offset"; from: 0; to: plate.travel; duration: plate.travel / plate.pxPerSecond * 1000 }
        ScriptAction { script: { plate.moving = false; plate.offset = 0; } }
    }

    Column {
        id: col
        x: 12
        y: 6
        width: plate.width - 24 - plate.trailingSpace
        spacing: 3

        Item {
            id: titleArea
            width: parent.width
            height: titleText.implicitHeight
            clip: true

            Text {
                id: titleText
                x: -plate.offset
                width: plate.moving ? implicitWidth : titleArea.width
                text: plate.title
                color: plate.theme.fg
                font.family: plate.theme.uiFontFamily
                font.pixelSize: 16
                font.weight: Font.Bold
                elide: plate.moving ? Text.ElideNone : Text.ElideRight
            }
            Text {
                visible: plate.moving
                x: titleText.x + titleText.implicitWidth + 24
                text: plate.title
                color: titleText.color
                font: titleText.font
            }
        }
        Text {
            id: detailText
            width: parent.width
            text: plate.detail
            color: plate.theme.fgMuted
            font.family: plate.theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontBody
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
    }

    UiWaveform {
        id: wave
        visible: plate.showWave
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        theme: plate.theme
        playing: plate.playing
        animate: plate.animate
    }
}
