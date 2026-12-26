// The decided tab (entry `tab`) as a real component: 26 high, a strip of text tabs (as wide as the text + 16), icon tabs (26 x 26 around a 16 icon) and closable tabs (text + 30, an 18 x 18 close button with a 12px cross always visible). At rest a tab is only text. The current item (under the pointer, or reached with the keys: one look for both) gets a light pill and a 1px accent line; the selected tab has an accent semibold label and a 2px accent line. When the tabs do not fit the strip scrolls (wheel or keys), with a 28 wide fade of the strip colour at the edge that hides tabs, the selected tab is scrolled into view, and the optional new-tab button (26 x 26) stays fixed at the right. A tab is a string, or an object { title, icon, closable, name }. Used by the tab specimen and by the window's own top bar.
import QtQuick

FocusScope {
    id: strip

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // Strings (a fixed text tab) or objects { title: "Home", icon: "home", closable: true, name: "accessible name" }; an `icon` without a `title` makes an icon tab.
    property var tabs: []
    // The selected tab.
    property int currentIndex: 0
    // The current item: under the pointer (it follows the pointer when it moves) or reached with the arrow keys; -1 for none. A specimen may set it.
    property int hotIndex: -1
    // Horizontal padding on each side of the label (the tab is as wide as the text + 2 x hPad).
    property int hPad: 8
    // The fixed new-tab button at the right, outside the scrolling part.
    property bool showNewTab: false
    // The colour of the strip behind the tabs, for the fade at the edges.
    property color fadeColor: theme.softCard
    // Folder look (entry `tab`): the view switch of a page card. The selected tab is filled like the section below it and
    // joins it (30 high, the line 2px under the label); the owner keeps that section's corner under the first tab square.
    property bool folder: false
    readonly property int stripHeight: folder ? 30 : 26
    signal tabSelected(int index)
    signal tabClosed(int index)
    signal newTabRequested()

    // Where the keys are (valid while keyNav is true); the pointer gives the current item back to the keys when it leaves.
    property int keyIndex: -1
    // The tab under a held mouse button (entry `interaction-states`: a 10 percent layer and a scale of 0.98); -1 for none.
    property int pressedIndex: -1
    // The tab whose close button has the pointer on it; -1 for none.
    property int closeHotIndex: -1
    property bool keyNav: false
    // Only for a specimen: draws the new-tab button as if the pointer were on it.
    property bool newTabHot: false

    readonly property int newTabSpace: showNewTab ? 30 : 0
    implicitWidth: row.implicitWidth + newTabSpace
    implicitHeight: stripHeight
    opacity: enabled ? 1 : 0.5
    activeFocusOnTab: true
    // A disabled strip (`enabled: false`) is at half opacity and takes no pointer or key; a single tab is disabled with `disabled: true` in its object.

    function item(i) {
        const t = tabs[i];
        if (typeof t === "string") return { title: t, icon: "", closable: false, name: t, disabled: false };
        return { title: t.title || "", icon: t.icon || "", closable: t.closable === true, name: t.name || "", disabled: t.disabled === true };
    }

    onActiveFocusChanged: {
        if (activeFocus) {
            keyNav = true;
            if (keyIndex < 0) keyIndex = currentIndex;
            if (!pointer.containsMouse) hotIndex = keyIndex;
        } else {
            keyNav = false;
            keyIndex = -1;
            if (!pointer.containsMouse) hotIndex = -1;
        }
    }

    // Scroll the strip so that tab `i` is fully visible.
    function reveal(i) {
        for (let k = 0; k < row.children.length; k++) {
            const c = row.children[k];
            if (c.index === i) {
                if (c.x < flick.contentX) flick.contentX = c.x;
                else if (c.x + c.width > flick.contentX + flick.width) flick.contentX = c.x + c.width - flick.width;
                return;
            }
        }
    }
    onCurrentIndexChanged: reveal(currentIndex)
    onWidthChanged: reveal(currentIndex)

    function moveKeys(delta) {
        keyNav = true;
        // A disabled tab is skipped by the keys.
        let k = keyIndex < 0 ? currentIndex : keyIndex;
        do { k += delta; } while (k >= 0 && k < tabs.length && item(k).disabled);
        if (k >= 0 && k < tabs.length) keyIndex = k;
        else if (keyIndex < 0) keyIndex = currentIndex;
        hotIndex = keyIndex;
        reveal(keyIndex);
    }
    Keys.onLeftPressed: moveKeys(-1)
    Keys.onRightPressed: moveKeys(1)
    Keys.onReturnPressed: if (hotIndex >= 0) tabSelected(hotIndex)
    Keys.onEnterPressed: if (hotIndex >= 0) tabSelected(hotIndex)
    Keys.onSpacePressed: if (hotIndex >= 0) tabSelected(hotIndex)
    Keys.onDeletePressed: if (hotIndex >= 0 && item(hotIndex).closable) tabClosed(hotIndex)

    Flickable {
        id: flick
        width: strip.width - strip.newTabSpace
        height: strip.stripHeight
        contentWidth: row.implicitWidth
        contentHeight: strip.stripHeight
        clip: true
        interactive: false
        boundsBehavior: Flickable.StopAtBounds

        Row {
            id: row
            spacing: 4
            Repeater {
                model: strip.tabs
                Rectangle {
                    id: tab
                    required property var modelData
                    required property int index
                    readonly property var info: strip.item(index)
                    readonly property bool iconTab: info.icon !== "" && !info.title
                    readonly property bool selected: index === strip.currentIndex
                    readonly property bool off: info.disabled
                    readonly property bool current: index === strip.hotIndex && !off
                    // The label (text or icon) width, which is also the width of the lines.
                    readonly property real labelWidth: iconTab ? 16 : label.implicitWidth
                    width: iconTab ? 26 : label.implicitWidth + strip.hPad + (info.closable ? 22 : strip.hPad)
                    height: strip.stripHeight
                    radius: strip.folder ? 6 : 8
                    scale: index === strip.pressedIndex ? 0.98 : 1.0
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                    // The pill is only for the current item.
                    color: strip.folder && selected ? strip.theme.sectionFill : current ? strip.theme.softHover : "transparent"
                    // The folder runs into the section below: square bottom corners.
                    Rectangle {
                        visible: strip.folder && tab.selected
                        y: parent.height - 8
                        width: parent.width
                        height: 8
                        color: strip.theme.sectionFill
                    }
                    // Disabled tab: half opacity, no pill, not clickable, skipped by the keys.
                    opacity: off ? 0.5 : 1
                    Accessible.role: Accessible.PageTab
                    Accessible.name: info.name || info.title || info.icon

                    readonly property color labelColor: selected ? strip.theme.accent : (current ? strip.theme.fg : strip.theme.fgMuted)
                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        visible: tab.index === strip.pressedIndex
                        color: Qt.rgba(strip.theme.fg.r, strip.theme.fg.g, strip.theme.fg.b, 0.10)
                    }
                    Text {
                        id: label
                        visible: !tab.iconTab
                        x: strip.hPad
                        anchors.verticalCenter: parent.verticalCenter
                        text: String(tab.info.title)
                        color: tab.labelColor
                        font.family: strip.theme.uiFontFamily
                        font.pixelSize: 11
                        font.weight: tab.selected ? Font.DemiBold : Font.Normal
                    }
                    UiIcon {
                        visible: tab.iconTab
                        anchors.centerIn: parent
                        theme: strip.theme
                        name: tab.info.icon
                        size: 16
                        color: tab.labelColor
                    }
                    // The close button of a closable tab: 18 x 18, a 12px cross, always visible, 4 from the right edge.
                    UiIcon {
                        visible: tab.info.closable === true
                        x: tab.width - 4 - 18 + 3
                        anchors.verticalCenter: parent.verticalCenter
                        theme: strip.theme
                        name: "close"
                        size: 12
                        // The cross turns red (danger) while the pointer is on the cross itself.
                        color: tab.index === strip.closeHotIndex ? strip.theme.danger : (tab.current ? strip.theme.fg : strip.theme.fgMuted)
                    }
                    // The selected line (2px) wins over the current-item line (1px); both the label width, on the bottom edge.
                    Rectangle {
                        visible: tab.selected || tab.current
                        width: tab.labelWidth
                        height: tab.selected ? 2 : 1
                        radius: height / 2
                        x: tab.iconTab ? 5 : strip.hPad
                        y: parent.height - height - (strip.folder ? 3 : 0)
                        color: strip.theme.accent
                    }
                }
            }
        }
    }

    // The fades: 28 wide, the colour of the strip, only on a side that hides tabs.
    Rectangle {
        visible: flick.contentX > 0.5
        width: 28
        height: 26
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: strip.fadeColor }
            GradientStop { position: 1; color: Qt.rgba(strip.fadeColor.r, strip.fadeColor.g, strip.fadeColor.b, 0) }
        }
    }
    Rectangle {
        visible: flick.contentX + flick.width < flick.contentWidth - 0.5
        x: flick.width - 28
        width: 28
        height: 26
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(strip.fadeColor.r, strip.fadeColor.g, strip.fadeColor.b, 0) }
            GradientStop { position: 1; color: strip.fadeColor }
        }
    }

    // The tooltip of an icon tab (entry `tooltip`): the tab's name, below the tab (provisional placement). Timing as decided (research tooltip.md round 4, option C): the pointer waits 500 ms; a tab reached within 300 ms after a tooltip closed shows it at once; the keys show it at once.
    readonly property var hotTab: {
        for (let k = 0; k < row.children.length; k++) if (row.children[k].index === hotIndex) return row.children[k];
        return null;
    }
    readonly property bool hotHasTip: hotTab !== null && hotTab.iconTab && !hotTab.off && hotTab.info.name !== ""
    property bool tipShown: false
    property real tipClosedAt: 0
    onHotHasTipChanged: syncTip()
    onHotIndexChanged: syncTip()
    function syncTip() {
        tipWait.stop();
        if (!hotHasTip) {
            if (tipShown) tipClosedAt = Date.now();
            tipShown = false;
        } else if (tipShown || !pointer.containsMouse || Date.now() - tipClosedAt < 300) {
            tipShown = true;
        } else {
            tipShown = false;
            tipWait.start();
        }
    }
    Timer {
        id: tipWait
        interval: 500
        onTriggered: strip.tipShown = strip.hotHasTip
    }
    UiTooltip {
        theme: strip.theme
        z: 10
        shown: strip.tipShown && strip.hotHasTip
        label: strip.hotTab ? strip.hotTab.info.name : ""
        // Dynamic placement (entry `tooltip`): below the tab, above it or growing to the left when the window has no room.
        anchorX: strip.hotTab ? Math.max(0, strip.hotTab.x - flick.contentX) : 0
        anchorY: 0
        anchorW: strip.hotTab ? strip.hotTab.width : 0
        anchorH: 26
    }

    // The new-tab button: an icon button (entry `icon-button`: 26 x 26, radius 6, a softDeep fill at rest, softHover under the pointer), fixed at the right, outside the scrolling part. Chosen 2026-12-22, option B of the new-tab prototype.
    Rectangle {
        id: newTab
        visible: strip.showNewTab
        x: strip.width - 26
        width: 26
        height: 26
        radius: 6
        color: newTabArea.containsMouse || strip.newTabHot ? strip.theme.softHover : strip.theme.softDeep
        Accessible.role: Accessible.Button
        Accessible.name: "New tab"
        UiIcon {
            anchors.centerIn: parent
            theme: strip.theme
            name: "add"
            size: 16
            color: newTabArea.containsMouse || strip.newTabHot ? strip.theme.fg : strip.theme.fgMuted
        }
        MouseArea {
            id: newTabArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: strip.newTabRequested()
        }
    }

    // The wheel scrolls the strip sideways (a vertical wheel too).
    WheelHandler {
        target: null
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const d = event.angleDelta.x !== 0 ? event.angleDelta.x : event.angleDelta.y;
            flick.contentX = Math.max(0, Math.min(Math.max(0, flick.contentWidth - flick.width), flick.contentX - d / 2));
        }
    }

    // One pointer area over the scrolling part. The current item follows the pointer only when it moves, is off in the gaps, and goes back to the keys (or to none) when the pointer leaves. A click on the close button of a closable tab closes it.
    MouseArea {
        id: pointer
        width: flick.width
        height: strip.stripHeight
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function at(x) {
            const cx = x + flick.contentX;
            for (let i = 0; i < row.children.length; i++) {
                const c = row.children[i];
                if (c.width > 0 && c.index !== undefined && cx >= c.x && cx < c.x + c.width) return c;
            }
            return null;
        }
        onPressed: mouse => { const c = at(mouse.x); strip.pressedIndex = (c && !c.off) ? c.index : -1; }
        onReleased: strip.pressedIndex = -1
        onCanceled: strip.pressedIndex = -1
        onPositionChanged: mouse => {
            const c = at(mouse.x);
            strip.hotIndex = (c && !c.off) ? c.index : -1;
            strip.closeHotIndex = (c && !c.off && c.info.closable === true && mouse.x + flick.contentX >= c.x + c.width - 4 - 18) ? c.index : -1;
        }
        onExited: { strip.hotIndex = strip.keyNav ? strip.keyIndex : -1; strip.pressedIndex = -1; strip.closeHotIndex = -1; }
        onClicked: mouse => {
            const c = at(mouse.x);
            if (!c || c.off) return;
            if (c.info.closable === true && mouse.x + flick.contentX >= c.x + c.width - 4 - 18) strip.tabClosed(c.index);
            else strip.tabSelected(c.index);
        }
    }
}
