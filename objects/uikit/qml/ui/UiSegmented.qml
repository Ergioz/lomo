// The decided segmented control (entry `segmented-control`) as a real component: a track of 30 holding equal segments of 24. The selected segment is a soft accent fill with a semibold accent label; the current item (pointer or keys, one look) is a soft tone only, and a stronger accent fill on the selected segment; the keys add the 2px accent bar on the segment's left edge; the arrows move the current item and Enter or Space select it. Single choice, or `multi` for several on at once (the days of the week). Used by the specimen and by the window's top bar.
import QtQuick

FocusScope {
    id: seg

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property var items: []
    // Optional Material Symbols names, same order as `items`; an item of "" is an icon alone.
    property var icons: []
    // The tint of the selected segment, for a control whose setting has a colour of its own (the paper filter).
    property color activeColor: theme.softAccent
    property color activeTextColor: theme.accent
    // Single choice: the selected index. Multiple choice: `multi` true and `selectedSet` a list of booleans.
    property int currentIndex: 0
    property bool multi: false
    property var selectedSet: []
    // The current item (under the pointer when it moves, or reached with the arrows); -1 for none. A specimen may set it.
    property int hotIndex: -1
    // The segment the owner's keys are on, when the owner handles the keys itself; -1 for none.
    property int focusedIndex: -1
    // Horizontal room around the longest label when the width is not set (the segments are equal).
    property int hPad: 12
    signal itemSelected(int index)
    signal itemToggled(int index)

    property int keyIndex: -1
    property bool keyNav: false

    // The longest label decides the equal segment width when no width is set (measured by hidden texts, so there is no binding loop).
    property real maxLabel: 0
    function noteWidth() {
        let w = 0;
        for (let i = 0; i < measure.count; i++) { const t = measure.itemAt(i); if (t) w = Math.max(w, t.implicitWidth); }
        maxLabel = w;
    }
    Repeater {
        id: measure
        model: seg.items
        Text {
            required property var modelData
            visible: false
            text: String(modelData)
            font.family: seg.theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
            onImplicitWidthChanged: seg.noteWidth()
            Component.onCompleted: seg.noteWidth()
        }
    }
    readonly property real segWidth: Math.max(24, maxLabel + 2 * hPad)
    implicitWidth: 6 + 3 * Math.max(0, items.length - 1) + segWidth * items.length
    implicitHeight: 30
    activeFocusOnTab: true

    readonly property real cellWidth: (width - 6 - 3 * Math.max(0, items.length - 1)) / Math.max(1, items.length)

    function isOn(i) { return multi ? !!selectedSet[i] : i === currentIndex; }
    function choose(i) {
        if (i < 0) return;
        if (multi) itemToggled(i); else itemSelected(i);
    }

    onActiveFocusChanged: {
        if (activeFocus) {
            keyNav = true;
            if (keyIndex < 0) keyIndex = multi ? 0 : currentIndex;
            if (!pointer.containsMouse) hotIndex = keyIndex;
        } else {
            keyNav = false;
            keyIndex = -1;
            if (!pointer.containsMouse) hotIndex = -1;
        }
    }
    function moveKeys(delta) {
        keyNav = true;
        keyIndex = Math.max(0, Math.min(items.length - 1, (keyIndex < 0 ? (multi ? 0 : currentIndex) : keyIndex) + delta));
        hotIndex = keyIndex;
    }
    Keys.onLeftPressed: moveKeys(-1)
    Keys.onRightPressed: moveKeys(1)
    Keys.onReturnPressed: choose(hotIndex)
    Keys.onEnterPressed: choose(hotIndex)
    Keys.onSpacePressed: choose(hotIndex)

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: seg.theme.controlFill(seg)
    }
    Row {
        x: 3
        y: 3
        spacing: 3
        Repeater {
            model: seg.items
            Rectangle {
                id: cell
                required property var modelData
                required property int index
                readonly property bool on: seg.isOn(index)
                readonly property bool keyed: index === seg.focusedIndex || (seg.keyNav && index === seg.keyIndex)
                readonly property bool current: index === seg.hotIndex || keyed
                width: seg.cellWidth
                height: seg.height - 6
                radius: 4
                readonly property string iconName: index < seg.icons.length ? String(seg.icons[index]) : ""
                readonly property color ink: on ? seg.activeTextColor : (current ? seg.theme.fg : seg.theme.fgMuted)
                color: on ? (current ? Qt.tint(seg.activeColor, seg.theme.withAlpha(seg.activeTextColor, 0.12)) : seg.activeColor) : (current ? seg.theme.hoverFill(seg) : "transparent")
                Rectangle {
                    visible: cell.keyed
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: 12
                    radius: 1
                    color: seg.theme.accent
                }
                Row {
                    anchors.centerIn: parent
                    spacing: 4
                    UiIcon {
                        theme: seg.theme
                        visible: cell.iconName !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        name: cell.iconName
                        color: cell.ink
                        size: 16
                    }
                    Text {
                        visible: text !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(cell.modelData)
                        color: cell.ink
                        font.family: seg.theme.uiFontFamily
                        font.pixelSize: 11
                        font.weight: cell.on ? Font.DemiBold : Font.Normal
                    }
                }
            }
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function at(x) {
            const rel = x - 3;
            if (rel < 0) return -1;
            const i = Math.floor(rel / (seg.cellWidth + 3));
            const within = rel - i * (seg.cellWidth + 3);
            return (i >= 0 && i < seg.items.length && within <= seg.cellWidth) ? i : -1;
        }
        onPositionChanged: mouse => { seg.hotIndex = at(mouse.x); }
        onExited: seg.hotIndex = seg.keyNav ? seg.keyIndex : -1
        onClicked: mouse => seg.choose(at(mouse.x))
    }
}
