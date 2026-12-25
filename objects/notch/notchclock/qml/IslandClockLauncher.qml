// Launcher tab of the clock panel: search the daemon's app index and act on an
// app right where it is shown.
//
// Two views of the same list, chosen with the icon switch next to the field
// (remembered): Grid (two large cards, actions under the text) and List (rows
// shaped like the Power pills, actions stacked on the right). The hovered or
// keyboard-selected item shows its two actions as icons (Focus or Open, and New
// window) and, below the list, a strip with one card per open window of that
// app, to focus one precisely.
//
// An app counts as running when a compositor window's app id matches its
// desktop entry. Enter focuses the app's most recent window, or launches it when
// none is open; Shift+Enter always launches a new instance. Keys (the field
// keeps focus): arrows move, Tab goes to the window strip (arrows pick, Enter
// focuses, Tab/Esc go back), Ctrl+G switches Grid/List, Esc clears then closes.
import QtQuick
import Quickshell
import "../../../uikit/qml"

Item {
    id: view

    required property var panel
    readonly property var theme: panel.theme

    readonly property bool gridMode: panel.launcherView === "grid"
    readonly property int gridColumns: 2
    // Sizes shared by the delegates, the scrolling and the panel's height.
    readonly property int listHeight: panel.launcherListHeight
    readonly property int stripHeight: panel.launcherStripHeight
    readonly property int gridCardH: 126
    readonly property int gridGap: 6
    readonly property int listRowH: 60
    readonly property int listGap: 4
    readonly property int stripCardH: 46
    readonly property int winW: 159
    readonly property int winGap: 6

    // Window app id -> lowercase desktop entry id, so `org.mozilla.firefox`
    // windows match a `firefox` entry. Rebuilt with the window list.
    readonly property var windowEntryIds: {
        const out = {};
        const wins = panel.windows || [];
        for (let i = 0; i < wins.length; i++) {
            const a = wins[i].appId || "";
            if (a === "" || out[a] !== undefined) continue;
            let entry = null;
            try { entry = DesktopEntries.heuristicLookup(a); } catch (e) {}
            out[a] = entry && entry.id ? String(entry.id).toLowerCase() : "";
        }
        return out;
    }

    function windowsOf(app) {
        const id = String(app.id).toLowerCase();
        const wins = panel.windows || [];
        const ids = windowEntryIds;
        return wins.filter(w => {
            const a = (w.appId || "").toLowerCase();
            return a !== "" && (a === id || ids[w.appId] === id);
        });
    }

    // [{ app, wins }]: running apps first while nothing is typed.
    readonly property var items: {
        const all = (panel.results || []).map(a => ({ app: a, wins: windowsOf(a) }));
        if (panel.searchQuery.trim() !== "") return all;
        return all.filter(x => x.wins.length > 0).concat(all.filter(x => x.wins.length === 0));
    }

    // Selection is kept by app id so a refreshed list does not move it.
    property string selectedAppId: ""
    readonly property int selectedIndex: {
        const i = items.findIndex(x => x.app.id === selectedAppId);
        return i >= 0 ? i : 0;
    }
    readonly property var selectedItem: items.length > 0 ? items[selectedIndex] : null
    readonly property bool stripVisible: selectedItem !== null && selectedItem.wins.length > 0
    // Window strip focus: -1 = the list has it, otherwise the picked window.
    property int windowPickIndex: -1
    onSelectedItemChanged: if (!selectedItem || windowPickIndex >= selectedItem.wins.length) windowPickIndex = -1

    function select(i) {
        if (i < 0 || i >= items.length) return;
        selectedAppId = items[i].app.id;
        ensureVisible(i);
    }

    function move(delta) {
        if (items.length === 0) return;
        select(Math.max(0, Math.min(items.length - 1, selectedIndex + delta)));
    }

    function ensureVisible(i) {
        if (gridMode) gridView.positionViewAtIndex(i, GridView.Contain);
        else listView.positionViewAtIndex(i, ListView.Contain);
    }

    function resetScroll() {
        gridView.contentY = 0;
        listView.contentY = 0;
    }

    // Hover selects, but only when the pointer really moved: results that
    // reflow or a list that scrolls under a resting pointer must not steal the
    // keyboard selection.
    property real hoverX: -1
    property real hoverY: -1
    function hoverSelect(area, mouse, id) {
        const p = area.mapToItem(null, mouse.x, mouse.y);
        if (p.x === hoverX && p.y === hoverY) return;
        hoverX = p.x;
        hoverY = p.y;
        selectedAppId = id;
        windowPickIndex = -1;
        enterNav();
    }

    function send(o) {
        if (panel.sendCommand) panel.sendCommand(JSON.stringify(o) + "\n");
    }

    function focusApp(x) {
        if (x.wins.length > 0) send({ type: "focusWindow", id: x.wins[0].id });
        else send({ type: "launch", id: x.app.id });
        panel.closeRequested();
    }

    function newInstance(x) {
        send({ type: "launch", id: x.app.id });
        panel.closeRequested();
    }

    function focusWin(w) {
        send({ type: "focusWindow", id: w.id });
        panel.closeRequested();
    }

    function setQuery(text) {
        panel.searchQuery = text;
        panel.requestSearch(text);
        selectedAppId = "";
        windowPickIndex = -1;
        resetScroll();
    }

    function workspaceLabel(w) {
        const list = panel.workspaces || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === w.workspaceId) return "Workspace " + list[i].idx;
        }
        return "";
    }

    NotchAppMeta { id: meta }

    function onKey(event) {
        const k = event.key;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        if (ctrl && k === Qt.Key_G) {
            panel.setLauncherView(gridMode ? "list" : "grid");
            event.accepted = true;
            return;
        }
        // Escape in the field: clear the text, then close. (With the keys on
        // the list it goes through `onEscapeNav`.)
        if (k === Qt.Key_Escape) {
            if (field.text !== "") setQuery("");
            else panel.closeRequested();
            event.accepted = true;
            return;
        }
        // Up, Down and Tab hand the keys to the list; Left and Right keep
        // moving the text cursor until the keys are already on the list.
        if (k === Qt.Key_Up || k === Qt.Key_Down || k === Qt.Key_Tab || k === Qt.Key_Backtab) enterNav();
        else if ((k === Qt.Key_Left || k === Qt.Key_Right) && !navMode) return;
        if (windowPickIndex >= 0 && selectedItem) {
            if (k === Qt.Key_Left) windowPickIndex = Math.max(0, windowPickIndex - 1);
            else if (k === Qt.Key_Right) windowPickIndex = Math.min(selectedItem.wins.length - 1, windowPickIndex + 1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) focusWin(selectedItem.wins[windowPickIndex]);
            else if (k === Qt.Key_Tab || k === Qt.Key_Backtab || k === Qt.Key_Up) windowPickIndex = -1;
            else return;
            event.accepted = true;
            return;
        }
        switch (k) {
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (selectedItem) (shift ? newInstance : focusApp)(selectedItem);
            break;
        case Qt.Key_Tab:
            if (selectedItem && selectedItem.wins.length > 0) windowPickIndex = 0;
            break;
        case Qt.Key_Down: move(gridMode ? gridColumns : 1); break;
        case Qt.Key_Up: move(gridMode ? -gridColumns : -1); break;
        case Qt.Key_Right: if (gridMode) move(1); break;
        case Qt.Key_Left: if (gridMode) move(-1); break;
        default:
            // Typing with the keys on the list goes back to the search field.
            if (navMode && !ctrl && !(event.modifiers & (Qt.AltModifier | Qt.MetaModifier))) {
                if (k === Qt.Key_Backspace) {
                    exitNav();
                    field.backspace();
                } else if (event.text.length === 1 && event.text >= " " && event.text !== "?") {
                    exitNav();
                    field.insertText(event.text);
                } else {
                    return;
                }
                event.accepted = true;
            }
            return;
        }
        event.accepted = true;
    }

    // Escape with the keys on the list: up one level (window strip, list,
    // then the search field). False lets the island close the panel.
    function onEscapeNav() {
        if (windowPickIndex >= 0) {
            windowPickIndex = -1;
            return true;
        }
        if (navMode) {
            exitNav();
            return true;
        }
        return false;
    }

    // Keyboard focus: the search field has it on open and while typing. Arrow
    // keys, Tab or hovering a card hand it to the island (`navMode`), which
    // keeps the shortcut keys, `?` included, working; typing returns to the field.
    property bool navMode: false

    function enterNav() {
        if (navMode) return;
        navMode = true;
        panel.focusRestoreRequested();
    }

    function exitNav() {
        navMode = false;
        windowPickIndex = -1;
        field.focusField();
    }

    function requestDeferredFieldFocus() {
        field.focusDeferred(() => panel.isOpen && panel.tabIndex === panel.tabLauncher);
    }

    Component.onCompleted: {
        panel.launcherHandler = view;
        if (panel.isOpen && panel.tabIndex === panel.tabLauncher) requestDeferredFieldFocus();
    }
    Component.onDestruction: if (panel.launcherHandler === view) panel.launcherHandler = null

    Connections {
        target: field
        function onHasFocusChanged() {
            if (field.hasFocus) view.navMode = false;
        }
    }

    Connections {
        target: panel
        function onLauncherFocusRequested() {
            view.selectedAppId = "";
            view.windowPickIndex = -1;
            view.navMode = false;
            view.resetScroll();
            view.requestDeferredFieldFocus();
        }
    }

    // ---- Parts ----

    // Shared card chrome for Grid cards and List rows: selection/hover fill,
    // accent focus ring, pointer-move selection and Shift+Click new window.
    component AppItemChrome: Rectangle {
        id: chrome
        required property var itemData
        required property int itemIndex
        readonly property bool isSelected: view.selectedIndex === itemIndex
        readonly property bool isRunning: itemData.wins.length > 0

        radius: 14
        color: isSelected ? theme.softAccent : itemMouse.containsMouse ? theme.softHover : theme.softDeep
        border.width: isSelected && view.windowPickIndex < 0 ? 1.5 : 0
        border.color: theme.accent
        Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutQuad } }

        MouseArea {
            id: itemMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: mouse => view.hoverSelect(itemMouse, mouse, chrome.itemData.app.id)
            onClicked: mouse => (mouse.modifiers & Qt.ShiftModifier) ? view.newInstance(chrome.itemData) : view.focusApp(chrome.itemData)
        }
    }

    // App cover: the icon from the desktop entry, else a glyph, with a dot for
    // a running app.
    component Cover: Rectangle {
        id: cover
        property var app
        property int running: 0
        property bool selected: false
        property real box: 44
        readonly property string iconName: app && app.icon ? app.icon : ""
        readonly property string iconSrc: iconName === "" ? ""
            : iconName.charAt(0) === "/" ? "file://" + iconName
            : Quickshell.iconPath(iconName, true)

        width: box
        height: box
        // App art on the radius scale: 14 for the big grid cover, 10 otherwise.
        radius: box >= 44 ? 14 : 10
        color: selected && !img.visible ? theme.accent : theme.softIconWell

        Image {
            id: img
            anchors.centerIn: parent
            width: cover.box * 0.64
            height: width
            source: cover.iconSrc
            sourceSize: Qt.size(96, 96)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            visible: status === Image.Ready
        }
        NotchGlyph {
            visible: !img.visible
            anchors.centerIn: parent
            name: cover.app ? meta.notchGlyph(cover.app.id + " " + cover.app.name) : "grid"
            size: cover.box * 0.5
            color: cover.selected ? theme.accentFg : theme.fgMuted
        }
        Rectangle {
            visible: cover.running > 0
            x: parent.width - width + 2
            y: -2
            width: 9
            height: 9
            radius: 5
            color: theme.success
            border.width: 1.5
            border.color: theme.surfaceCard
        }
    }

    function statusText(x) {
        const n = x.wins.length;
        return n > 1 ? n + " windows" : n === 1 ? "1 window" : (x.app.genericName || "");
    }

    // ---- Layout ----
    Column {
        anchors.fill: parent
        spacing: 8

        Row {
            width: parent.width
            spacing: 8

            NotchTextField {
                id: field
                width: parent.width - 8 - 84
                height: 32
                theme: view.theme
                icon: "search"
                placeholder: "Search apps…"
                placeholderWhenFocused: true
                text: panel.searchQuery
                onEdited: view.setQuery(text)
                onKeyPressed: event => view.onKey(event)
            }

            NotchSegmentedControl {
                width: 84
                theme: view.theme
                tabs: ["", ""]
                icons: ["grid", "list"]
                currentIndex: view.gridMode ? 0 : 1
                onTabSelected: i => {
                    panel.setLauncherView(i === 0 ? "grid" : "list");
                    field.focusField();
                }
            }
        }

        // The app list.
        NotchCard {
            theme: view.theme
            height: 12 + view.listHeight + 12

            GridView {
                id: gridView
                visible: view.gridMode
                x: 12
                y: 12
                width: parent.width - 24 + view.gridGap
                height: view.listHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                cellWidth: Math.floor(width / view.gridColumns)
                cellHeight: view.gridCardH + view.gridGap
                cacheBuffer: view.gridCardH * 2
                model: view.gridMode ? view.items : []

                delegate: Item {
                    id: cardCell
                    required property var modelData
                    required property int index
                    width: gridView.cellWidth
                    height: gridView.cellHeight

                    AppItemChrome {
                        id: card
                        itemData: cardCell.modelData
                        itemIndex: cardCell.index
                        width: cardCell.width - view.gridGap
                        height: view.gridCardH

                        Cover {
                            x: (parent.width - width) / 2
                            y: 10
                            box: 48
                            app: card.itemData.app
                            running: card.itemData.wins.length
                            selected: card.isSelected
                        }
                        Text {
                            x: 8
                            y: 64
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: card.itemData.app.name
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }
                        Text {
                            x: 8
                            y: 79
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            elide: Text.ElideRight
                            text: view.statusText(card.itemData)
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                            font.weight: Font.Medium
                        }
                        Row {
                            visible: card.isSelected
                            x: (parent.width - width) / 2
                            y: 96
                            spacing: 6
                            NotchIconButton {
                                visible: card.isRunning
                                theme: view.theme
                                size: 24
                                width: 56
                                icon: "plus"
                                tone: "fg"
                                onClicked: view.newInstance(card.itemData)
                            }
                            NotchIconButton {
                                theme: view.theme
                                size: 24
                                width: card.isRunning ? 56 : 118
                                icon: card.isRunning ? "maximize" : "play_arrow"
                                tone: "accent"
                                emphasis: true
                                onClicked: view.focusApp(card.itemData)
                            }
                        }
                    }
                }
            }

            ListView {
                id: listView
                visible: !view.gridMode
                x: 12
                y: 12
                width: parent.width - 24
                height: view.listHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: view.listGap
                cacheBuffer: view.listRowH * 4
                model: view.gridMode ? [] : view.items

                delegate: AppItemChrome {
                    id: row
                    required property var modelData
                    required property int index
                    itemData: modelData
                    itemIndex: index
                    width: listView.width
                    height: view.listRowH

                    Cover {
                        id: rowCover
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        box: 38
                        app: row.itemData.app
                        running: row.itemData.wins.length
                        selected: row.isSelected
                    }
                    Column {
                        anchors.left: rowCover.right
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 46
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: row.itemData.app.name
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: row.isRunning ? "Running · " + view.statusText(row.itemData) : view.statusText(row.itemData)
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                            font.weight: Font.Medium
                        }
                    }
                    Column {
                        visible: row.isSelected
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        NotchIconButton {
                            theme: view.theme
                            size: 24
                            width: 28
                            icon: row.isRunning ? "maximize" : "play_arrow"
                            tone: "accent"
                            emphasis: true
                            onClicked: view.focusApp(row.itemData)
                        }
                        NotchIconButton {
                            visible: row.isRunning
                            theme: view.theme
                            size: 24
                            width: 28
                            icon: "plus"
                            tone: "fg"
                            onClicked: view.newInstance(row.itemData)
                        }
                    }
                }
            }

            Column {
                visible: view.items.length === 0
                anchors.centerIn: parent
                spacing: 6
                NotchGlyph {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: "search"
                    size: 22
                    color: theme.fgMuted
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: panel.searchQuery.trim() === "" ? "Loading…" : "No apps match"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                }
            }
        }

        // The windows of the selected app: pick the one to focus. Only there
        // when the app has windows (the panel shrinks without it).
        NotchCard {
            id: winCard
            theme: view.theme
            visible: view.stripVisible
            height: view.stripHeight
            readonly property var wins: view.selectedItem ? view.selectedItem.wins : []

            NotchSectionLabel {
                theme: view.theme
                x: 12
                y: 12
                height: 14
                text: view.selectedItem
                    ? view.selectedItem.app.name.toUpperCase() + " · " + winCard.wins.length + (winCard.wins.length === 1 ? " WINDOW" : " WINDOWS")
                    : ""
                verticalAlignment: Text.AlignVCenter
            }
            Flickable {
                id: strip
                x: 12
                y: 32
                width: parent.width - 24
                height: view.stripCardH
                clip: true
                contentWidth: stripRow.width
                contentHeight: height
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick

                Connections {
                    target: view
                    function onWindowPickIndexChanged() {
                        if (view.windowPickIndex < 0) return;
                        const left = view.windowPickIndex * (view.winW + view.winGap);
                        if (left < strip.contentX) strip.contentX = left;
                        else if (left + view.winW > strip.contentX + strip.width) strip.contentX = left + view.winW - strip.width;
                    }
                }

                Row {
                    id: stripRow
                    spacing: view.winGap

                    Repeater {
                        model: winCard.wins
                        delegate: Rectangle {
                            id: windowCard
                            required property var modelData
                            required property int index
                            readonly property bool isPicked: view.windowPickIndex === index
                            readonly property string subtitle: view.workspaceLabel(modelData)

                            width: view.winW
                            height: view.stripCardH
                            radius: 10
                            color: isPicked ? theme.softAccent : wMouse.containsMouse ? theme.softHover : theme.softDeep
                            border.width: isPicked ? 1.5 : 0
                            border.color: theme.accent
                            Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutQuad } }

                            MouseArea {
                                id: wMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: view.focusWin(windowCard.modelData)
                            }
                            Rectangle {
                                id: wWell
                                x: 8
                                anchors.verticalCenter: parent.verticalCenter
                                width: 30
                                height: 30
                                radius: 10
                                color: modelData.focused === true ? theme.softAccentFill : theme.softIconWell
                                NotchGlyph {
                                    anchors.centerIn: parent
                                    name: meta.notchGlyph((modelData.appId || "") + " " + (modelData.title || ""))
                                    size: 15
                                    color: modelData.focused === true ? theme.accent : theme.fgMuted
                                }
                            }
                            Column {
                                anchors.left: wWell.right
                                anchors.leftMargin: 8
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 1
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: windowCard.modelData.title || windowCard.modelData.appId || ""
                                    color: theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                    font.weight: windowCard.isPicked ? Font.Bold : Font.DemiBold
                                }
                                Text {
                                    width: parent.width
                                    elide: Text.ElideRight
                                    text: (windowCard.modelData.focused === true ? "Focused" : windowCard.subtitle) + (windowCard.modelData.focused === true && windowCard.subtitle !== "" ? " · " + windowCard.subtitle : "")
                                    color: theme.fgMuted
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontMicro
                                    font.weight: Font.Medium
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
