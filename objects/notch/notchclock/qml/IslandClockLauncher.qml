// Launcher tab of the clock panel: search the daemon's app index and act on an
// app right where it is shown.
//
// Two views of the same list, chosen with the icon switch next to the field
// (remembered): Grid (two columns of `UiLauncherCard`) and List (one column of
// the same card), in one section. The hovered or selected card is
// `sectionCurrent`; the selected one, which the keys act on, also has the 2px accent bar and shows its
// action (Focus or Open) as an icon button; below the list, a strip with one
// card per open window of that app, to focus one precisely. Shift+click opens a
// new window.
//
// An app counts as running when a compositor window's app id matches its
// desktop entry. Enter focuses the app's most recent window, or launches it when
// none is open; Shift+Enter always launches a new instance. Keys (the field
// keeps focus): arrows move, Tab goes to the window strip (arrows pick, Enter
// focuses, Tab/Esc go back), Ctrl+G switches Grid/List, Esc clears then closes.
import QtQuick
import Quickshell
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var panel
    readonly property var theme: panel.theme

    readonly property bool gridMode: panel.launcherView === "grid"
    readonly property int gridColumns: 2
    // Sizes shared by the delegates, the scrolling and the panel's height.
    readonly property int listHeight: panel.launcherListHeight
    readonly property int stripHeight: panel.launcherStripHeight
    readonly property int gridCardH: 60
    readonly property int gridGap: 6
    readonly property int listRowH: 38
    readonly property int listGap: 4
    readonly property int stripCardH: 38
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

    // Selection is kept by app id so a refreshed list does not move it. This view
    // does not follow the keyNav rule (selectedIndex: -1 on open): the field keeps
    // the keys and the selected app is what Enter acts on, so it is shown on open.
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
    function hoverSelect(item, pos, id) {
        const p = item.mapToItem(null, pos.x, pos.y);
        if (p.x === hoverX && p.y === hoverY) return;
        // The first event only records where the pointer is: a card that appears
        // or enters under a resting pointer must not take the selection.
        const first = hoverX < 0;
        hoverX = p.x;
        hoverY = p.y;
        if (first) return;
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

    // One app as the adopted launcher card (`UiLauncherCard`): `sectionCurrent` when
    // selected or hovered, the Focus or Open icon on the selected one. The click
    // focuses or opens, Shift+click opens a new window; the pointer moving over
    // it selects it.
    component AppCard: UiLauncherCard {
        id: appCard
        required property var itemData
        required property int itemIndex

        theme: view.theme
        name: itemData.app.name
        status: view.statusText(itemData)
        source: view.iconSource(itemData.app)
        fallbackIcon: meta.resolveGlyph(itemData.app.id + " " + itemData.app.name)
        selected: view.selectedIndex === itemIndex
        running: itemData.wins.length > 0
        onActivated: (Qt.application.keyboardModifiers & Qt.ShiftModifier) ? view.newInstance(itemData) : view.focusApp(itemData)
        onActionClicked: view.focusApp(itemData)
        onNewClicked: view.newInstance(itemData)

        Rectangle {
            visible: appCard.selected && view.windowPickIndex < 0
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: Math.max(12, parent.height - 24)
            radius: 1
            color: view.theme.accent
        }

        HoverHandler {
            onPointChanged: view.hoverSelect(appCard, point.position, appCard.itemData.app.id)
        }
    }

    function iconSource(app) {
        const name = app && app.icon ? app.icon : "";
        if (name === "") return "";
        return name.charAt(0) === "/" ? "file://" + name : Quickshell.iconPath(name, true);
    }

    function statusText(x) {
        const n = x.wins.length;
        return n > 1 ? n + " windows" : n === 1 ? "1 window" : (x.app.genericName || "Not running");
    }

    // ---- Layout ----
    Column {
        anchors.fill: parent
        spacing: 6

        Row {
            width: parent.width
            spacing: 8

            UiTextField {
                id: field
                // The row is as high as the view switch beside it (30).
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 8 - 84
                dense: true
                theme: view.theme
                icon: "search"
                placeholder: "Search apps…"
                placeholderWhenFocused: true
                text: panel.searchQuery
                onEdited: view.setQuery(text)
                onKeyPressed: event => view.onKey(event)
            }

            UiSegmented {
                width: 84
                theme: view.theme
                items: ["", ""]
                icons: ["grid", "list"]
                currentIndex: view.gridMode ? 0 : 1
                onItemSelected: i => {
                    panel.setLauncherView(i === 0 ? "grid" : "list");
                    field.focusField();
                }
            }
        }

        // The app list.
        // The cards are rows of one section, 6 from its edges. The section is a
        // sibling, not their parent: the action on the current row keeps `softDeep`.
        Item {
            width: parent.width
            height: view.listHeight + 12

            UiSection {
                anchors.fill: parent
                theme: view.theme
            }

            GridView {
                id: gridView
                visible: view.gridMode
                x: 6
                y: 6
                width: parent.width - 12 + view.gridGap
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

                    AppCard {
                        itemData: cardCell.modelData
                        itemIndex: cardCell.index
                        width: cardCell.width - view.gridGap
                        height: view.gridCardH
                    }
                }
            }

            ListView {
                id: listView
                visible: !view.gridMode
                x: 6
                y: 6
                width: parent.width - 12
                height: view.listHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                spacing: view.listGap
                cacheBuffer: view.listRowH * 4
                model: view.gridMode ? [] : view.items

                delegate: AppCard {
                    id: row
                    required property var modelData
                    required property int index
                    row: true
                    itemData: modelData
                    itemIndex: index
                    width: listView.width
                    height: view.listRowH
                }
            }

            Column {
                visible: view.items.length === 0
                anchors.centerIn: parent
                spacing: 6
                UiIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    theme: view.theme
                    name: "search"
                    size: 20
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
        UiSection {
            id: winCard
            width: parent.width
            theme: view.theme
            visible: view.stripVisible
            height: view.stripHeight
            readonly property var wins: view.selectedItem ? view.selectedItem.wins : []

            UiSectionLabel {
                theme: view.theme
                x: 12
                y: 12
                height: 14
                text: view.selectedItem
                    ? view.selectedItem.app.name + " · " + winCard.wins.length + (winCard.wins.length === 1 ? " window" : " windows")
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
                            radius: 6
                            color: isPicked || wMouse.containsMouse ? theme.sectionCurrent : theme.controlFill(windowCard)
                            Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            // Keyboard focus (Tab to the strip): the 2px accent bar.
                            Rectangle {
                                visible: windowCard.isPicked
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: Math.max(12, parent.height - 24)
                                radius: 1
                                color: theme.accent
                            }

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
                                width: 30 // audit-ok: tooltip, the well is decoration inside a card, not a control
                                height: 30
                                radius: 6
                                color: modelData.focused === true ? theme.softAccent : theme.softIconWell
                                UiIcon {
                                    anchors.centerIn: parent
                                    theme: view.theme
                                    name: meta.resolveGlyph((modelData.appId || "") + " " + (modelData.title || ""))
                                    size: 16
                                    color: modelData.focused === true ? theme.accent : theme.fgMuted
                                }
                            }
                            Column {
                                anchors.left: wWell.right
                                anchors.leftMargin: 8
                                anchors.right: parent.right
                                anchors.rightMargin: 8
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 3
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
