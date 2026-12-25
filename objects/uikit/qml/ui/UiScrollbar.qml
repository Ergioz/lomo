// The decided scrollbar (entry `scrollbar`) as a real component: an auto-hiding 4px overlay thumb (`fgMuted` at 0.55, radius 2, no track) inside a 12px hit area on the right edge; invisible at rest, shown on hover, drag or while scrolling (140 ms fade).
import QtQuick

Item {
    id: bar

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // Optional Flickable to track; when null, the owner drives `position`, `pageSize` and `active` directly.
    property Flickable target: null
    property real position: target ? target.visibleArea.yPosition : 0
    property real pageSize: target ? target.visibleArea.heightRatio : 0.45
    property bool active: target ? (target.moving || target.flicking) : false
    property bool dragging: false
    property real dragOffsetY: 0
    readonly property bool needed: pageSize < 0.999
    readonly property bool shown: needed && (active || dragging || barHover.containsMouse)

    implicitWidth: 12
    width: implicitWidth

    readonly property real minThumbH: 24
    readonly property real thumbH: Math.max(minThumbH, Math.min(height, height * pageSize))
    readonly property real maxThumbY: Math.max(0, height - thumbH)

    function scrollToPointer(mouseY) {
        if (!target || maxThumbY <= 0) return;
        const maxContentY = Math.max(0, target.contentHeight - target.height);
        const frac = Math.max(0, Math.min(1, (mouseY - dragOffsetY) / maxThumbY));
        target.contentY = frac * maxContentY;
    }

    Rectangle {
        id: thumb
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(0, Math.min(bar.maxThumbY, bar.position * bar.height))
        width: 4
        height: bar.thumbH
        radius: 2
        color: bar.theme.fgMuted
        opacity: bar.shown ? (bar.dragging ? 0.85 : 0.55) : 0.0

        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: barHover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: (bar.target && bar.needed) ? Qt.LeftButton : Qt.NoButton
        cursorShape: (bar.target && bar.needed) ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: mouse => {
            if (!bar.target || !bar.needed) return;
            bar.dragging = true;
            if (mouse.y >= thumb.y && mouse.y <= thumb.y + bar.thumbH) {
                bar.dragOffsetY = mouse.y - thumb.y;
            } else {
                bar.dragOffsetY = bar.thumbH / 2;
                bar.scrollToPointer(mouse.y);
            }
        }
        onPositionChanged: mouse => {
            if (bar.dragging) bar.scrollToPointer(mouse.y);
        }
        onReleased: bar.dragging = false
        onCanceled: bar.dragging = false
    }
}
