// System Tray (SNI) Background App Manager sub-view for the Monitor tab:
//   - Lists every running StatusNotifierItem background app with icon, name,
//     and status/tooltip.
//   - Per-app controls:
//       * Open / Restore: activates the SNI item (and focuses its Niri window
//         when present), then closes the notch so the app is immediately usable.
//       * Menu: renders the app's DBusMenu natively inside the panel via
//         `QsMenuOpener` (with submenu navigation).
//       * Quit / Close: triggers the app's Quit/Exit SNI menu entry when
//         available, or closes its matching Niri window.
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var theme
    property var windows: []

    signal focusWindowRequested(var windowId)
    signal closeWindowRequested(var windowId)
    signal closeNotchRequested()

    // Non-null when viewing an app's native SNI menu inside the panel.
    property var menuTargetItem: null
    property var menuStack: []
    // :focus-visible rule (entry `interaction-states`): no keyboard focus bar on open.
    property int selectedIndex: -1
    property int menuSelectedIndex: -1
    property bool keyNav: false
    property bool menuKeyNav: false
    property point lastPointerPos: Qt.point(-1, -1)

    // Quit is armed per app (target = item key); the second press confirms.
    NotchArm { id: quitArm }

    function clearKeyNav() {
        if (keyNav || selectedIndex >= 0) {
            keyNav = false;
            selectedIndex = -1;
        }
        if (menuKeyNav || menuSelectedIndex >= 0) {
            menuKeyNav = false;
            menuSelectedIndex = -1;
        }
    }

    function notePointerMove(x, y) {
        if (lastPointerPos.x < 0) {
            lastPointerPos = Qt.point(x, y);
            return;
        }
        if (Math.abs(x - lastPointerPos.x) > 2 || Math.abs(y - lastPointerPos.y) > 2) {
            lastPointerPos = Qt.point(x, y);
            clearKeyNav();
        }
    }

    HoverHandler {
        onPointChanged: view.notePointerMove(point.position.x, point.position.y)
    }

    // Shortcut rows for the current state: the app list or an app's native menu.
    readonly property var hintRows: {
        if (menuTargetItem !== null) {
            const entries = activeMenuOpener.children ? activeMenuOpener.children.values : [];
            let selectable = 0;
            for (let i = 0; i < entries.length; i++) {
                if (!entries[i].isSeparator && entries[i].enabled) selectable++;
            }
            const row = [];
            if (selectable > 1) row.push({ key: "↑↓", label: "Move" });
            if (selectable > 0) row.push({ key: "↵", label: "Select" });
            row.push({ key: "←/⌫", label: "Up" }, { key: "Esc", label: "Back" });
            return [row];
        }
        const items = SystemTray.items.values;
        const sel = (selectedIndex >= 0 && selectedIndex < items.length) ? items[selectedIndex] : null;
        const row = [];
        if (items.length > 1) row.push({ key: "↑↓", label: "Move" });
        if (sel) {
            row.push({ key: "↵", label: "Open" });
            if (sel.hasMenu) row.push({ key: "M", label: "Menu" });
            // Without a window to close, K on an app with a menu opens that menu to pick Quit.
            const viaMenu = sel.hasMenu && !findMatchingWindow(sel);
            row.push({ key: "K", label: viaMenu ? "Quit…" : (quitArm.isArmed(itemKey(sel), "quit") ? "Confirm quit" : "Quit") });
        }
        row.push({ key: "Esc", label: quitArm.armed ? "Cancel" : "Back" });
        return [row];
    }

    function itemKey(item) {
        return item ? String(item.id || displayName(item)) : "";
    }

    function disarmQuit() {
        quitArm.disarm();
    }

    function resetState() {
        menuTargetItem = null;
        menuStack = [];
        selectedIndex = -1;
        menuSelectedIndex = -1;
        keyNav = false;
        menuKeyNav = false;
        disarmQuit();
    }

    function handleKeyPressed(event) {
        const k = event.key;
        // One-shot keys act once; only focus movement repeats.
        if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;
        if (k !== Qt.Key_K && k !== Qt.Key_X && k !== Qt.Key_Delete) disarmQuit();
        if (menuTargetItem !== null) {
            const entries = activeMenuOpener.children ? activeMenuOpener.children.values : [];
            const count = entries.length;
            if (k === Qt.Key_Left || k === Qt.Key_Backspace) {
                return handleEscape();
            }
            if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
                // Skip separators and disabled entries; -1 means nothing focused yet.
                menuKeyNav = true;
                let next = menuSelectedIndex;
                if (next < 0) next = (k === Qt.Key_Down) ? -1 : count;
                for (let step = 0; step < count; step++) {
                    next = (k === Qt.Key_Down) ? (next + 1) % count : (next - 1 + count) % count;
                    if (!entries[next].isSeparator && entries[next].enabled) break;
                }
                menuSelectedIndex = next;
                trayMenuList.positionViewAtIndex(menuSelectedIndex, ListView.Contain);
                return true;
            }
            if (count > 0 && menuSelectedIndex >= 0 && menuSelectedIndex < count && (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)) {
                const entry = entries[menuSelectedIndex];
                if (entry && !entry.isSeparator && entry.enabled) {
                    if (entry.hasChildren) {
                        menuStack = menuStack.concat([entry]);
                        menuSelectedIndex = -1;
                        menuKeyNav = false;
                    } else {
                        entry.triggered();
                        resetState();
                    }
                    return true;
                }
            }
            return false;
        }

        const items = SystemTray.items.values;
        const count = items.length;
        if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
            keyNav = true;
            if (selectedIndex < 0) selectedIndex = (k === Qt.Key_Down) ? 0 : (count - 1);
            else selectedIndex = (k === Qt.Key_Down) ? (selectedIndex + 1) % count : (selectedIndex - 1 + count) % count;
            trayAppsList.positionViewAtIndex(selectedIndex, ListView.Contain);
            return true;
        }
        if (count > 0 && selectedIndex >= 0 && selectedIndex < count) {
            const item = items[selectedIndex];
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_O) {
                const win = findMatchingWindow(item);
                if (win) focusWindowRequested(win.id);
                item.activate();
                closeNotchRequested();
                return true;
            }
            if (k === Qt.Key_M && item.hasMenu) {
                menuStack = [];
                menuSelectedIndex = -1;
                menuKeyNav = false;
                menuTargetItem = item;
                return true;
            }
            if (k === Qt.Key_K || k === Qt.Key_X || k === Qt.Key_Delete) {
                const win = findMatchingWindow(item);
                if (!win && item.hasMenu) {
                    // No window to close: let the user pick Quit in the app's own menu.
                    menuStack = [];
                    menuSelectedIndex = -1;
                    menuKeyNav = false;
                    menuTargetItem = item;
                    return true;
                }
                // Quitting is irreversible: arm on the first press, confirm on the second.
                if (!quitArm.press(itemKey(item), "quit", false)) return true;
                if (win) closeWindowRequested(win.id);
                else item.secondaryActivate();
                return true;
            }
        }
        return false;
    }

    function handleEscape() {
        if (quitArm.armed) {
            quitArm.disarm();
            return true;
        }
        if (menuStack.length > 0) {
            const next = menuStack.slice(0, menuStack.length - 1);
            menuStack = next;
            menuSelectedIndex = -1;
            menuKeyNav = false;
            return true;
        }
        if (menuTargetItem !== null) {
            menuTargetItem = null;
            menuSelectedIndex = -1;
            menuKeyNav = false;
            return true;
        }
        return false;
    }

    function displayName(item) {
        if (!item) return "App";
        return item.tooltipTitle || item.title || item.id || "Background App";
    }

    function findMatchingWindow(item) {
        if (!item || !windows || windows.length === 0) return null;
        const idLow = (item.id || "").toLowerCase();
        const titleLow = (item.title || item.tooltipTitle || "").toLowerCase();
        for (let i = 0; i < windows.length; i++) {
            const w = windows[i];
            const appId = (w.appId || "").toLowerCase();
            const wTitle = (w.title || "").toLowerCase();
            if (idLow && (appId === idLow || appId.indexOf(idLow) >= 0 || idLow.indexOf(appId) >= 0 && appId.length >= 3)) {
                return w;
            }
            if (titleLow && wTitle && (wTitle.indexOf(titleLow) >= 0 || titleLow.indexOf(wTitle) >= 0)) {
                return w;
            }
        }
        return null;
    }

    function cleanLabel(text) {
        return (text || "").replace(/&/g, "").trim();
    }

    function findMenuEntryByRegex(entries, regex) {
        if (!entries) return null;
        for (let i = 0; i < entries.length; i++) {
            const e = entries[i];
            if (!e || e.isSeparator || !e.enabled || e.hasChildren) continue;
            if (regex.test(cleanLabel(e.text))) return e;
        }
        return null;
    }

    // Exposed so IslandBatteryPanel sizes the DBusMenu card tightly to its entries (no empty gap).
    readonly property real menuContentHeight: {
        const entries = activeMenuOpener.children ? activeMenuOpener.children.values : [];
        if (entries.length === 0) return 30;
        let h = 0;
        for (let i = 0; i < entries.length; i++) {
            h += entries[i].isSeparator ? 9 : 30;
        }
        h += Math.max(0, entries.length - 1) * 3;
        return h;
    }

    // Active QsMenuOpener for the in-panel menu drill-down.
    QsMenuOpener {
        id: activeMenuOpener
        menu: view.menuStack.length > 0
            ? view.menuStack[view.menuStack.length - 1]
            : (view.menuTargetItem && view.menuTargetItem.hasMenu ? view.menuTargetItem.menu : null)
    }

    // =========================================================================
    // VIEW 1: BACKGROUND APPS LIST
    // =========================================================================
    Column {
        anchors.fill: parent
        visible: view.menuTargetItem === null
        spacing: 8

        Item {
            width: parent.width
            height: 22

            UiSectionLabel {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                text: "Background apps · " + SystemTray.items.values.length
            }
        }

        Rectangle {
            width: parent.width
            // Adaptive card: sized to the number of apps (max 5), never taller.
            height: Math.min(Math.max(SystemTray.items.values.length, 1), 5) * 50 + 8
            radius: 6
            color: theme.sectionFill
            readonly property bool uiSection: true

            ListView {
                id: trayAppsList
                anchors.fill: parent
                anchors.margins: 6
                model: SystemTray.items
                // Only clip when the list actually scrolls (> 5 apps), so button tooltips never get cropped.
                clip: SystemTray.items.values.length > 5
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    required property int index
                    readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index
                    width: ListView.view.width
                    height: 46
                    radius: 6
                    scale: appRowMouse.pressed ? 0.98 : 1.0
                    readonly property bool uiCurrent: kbdFocused || appRowMouse.containsMouse
                    color: uiCurrent ? theme.sectionCurrent : theme.softClear
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    // Pressed overlay (entry `interaction-states`).
                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        visible: appRowMouse.pressed
                        color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                    }

                    // 2px left focus bar (entry `interaction-states`).
                    Rectangle {
                        visible: appRow.kbdFocused
                        x: 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: Math.min(20, Math.max(12, parent.height * 0.48))
                        radius: 1
                        color: theme.accent
                    }

                    // Per-row menu opener so Open/Quit can inspect SNI actions immediately.
                    QsMenuOpener {
                        id: rowMenuOpener
                        menu: appRow.modelData && appRow.modelData.hasMenu ? appRow.modelData.menu : null
                    }

                    function triggerOpen() {
                        const item = appRow.modelData;
                        const win = view.findMatchingWindow(item);
                        if (win) {
                            view.focusWindowRequested(win.id);
                        }
                        if (!item.onlyMenu) {
                            item.activate();
                        } else if (rowMenuOpener.children && rowMenuOpener.children.values) {
                            const showEntry = view.findMenuEntryByRegex(
                                rowMenuOpener.children.values,
                                /^(open|show|restore|window|apri|mostra|ripristina)/i
                            );
                            if (showEntry) showEntry.triggered();
                            else item.activate();
                        }
                        view.closeNotchRequested();
                    }

                    readonly property bool quitArmed: quitArm.isArmed(view.itemKey(modelData), "quit")

                    // Pointer-armed Quit is cancelled when the pointer leaves the row.
                    HoverHandler {
                        onHoveredChanged: if (!hovered) quitArm.pointerLeft(view.itemKey(appRow.modelData))
                    }

                    function triggerQuit() {
                        const item = appRow.modelData;
                        // Irreversible: first click arms ("Quit?"), second confirms.
                        if (!quitArm.press(view.itemKey(item), "quit", true)) return;
                        if (rowMenuOpener.children && rowMenuOpener.children.values) {
                            const quitEntry = view.findMenuEntryByRegex(
                                rowMenuOpener.children.values,
                                /\b(quit|exit|close|shutdown|esci|chiudi|termina)\b/i
                            );
                            if (quitEntry) {
                                quitEntry.triggered();
                                return;
                            }
                        }
                        const win = view.findMatchingWindow(item);
                        if (win) {
                            view.closeWindowRequested(win.id);
                            return;
                        }
                        if (item.hasMenu) {
                            view.menuStack = [];
                            view.menuTargetItem = item;
                        } else {
                            item.secondaryActivate();
                        }
                    }

                    MouseArea {
                        id: appRowMouse
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.right: rowActions.left
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: mouse => {
                            const p = mapToItem(view, mouse.x, mouse.y);
                            view.notePointerMove(p.x, p.y);
                        }
                        onClicked: {
                            view.clearKeyNav();
                            appRow.triggerOpen();
                        }
                    }

                    // Icon well
                    Rectangle {
                        id: appIconWell
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 30
                        height: 30
                        radius: 6
                        color: theme.trayIconPlate

                        Image {
                            anchors.centerIn: parent
                            width: 18
                            height: 18
                            source: appRow.modelData.icon
                            sourceSize: Qt.size(32, 32)
                            fillMode: Image.PreserveAspectFit
                            smooth: true
                        }
                    }

                    // Title + subtitle
                    Column {
                        anchors.left: appIconWell.right
                        anchors.leftMargin: 8
                        anchors.right: rowActions.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 3

                        Text {
                            width: parent.width
                            text: view.displayName(appRow.modelData)
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: appRow.modelData.tooltipDescription
                                || (appRow.modelData.status === Status.NeedsAttention ? "Needs attention" : "Running in background")
                            color: appRow.modelData.status === Status.NeedsAttention ? theme.accent : theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                            elide: Text.ElideRight
                        }
                    }

                    // Action buttons: Open/Maximize, Menu, Quit
                    Row {
                        id: rowActions
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        UiButton {
                            theme: view.theme
                            dense: true
                            main: true
                            icon: "open_in_new"
                            text: "Open"
                            onClicked: appRow.triggerOpen()
                        }

                        NotchIconButton {
                            visible: appRow.modelData.hasMenu
                            theme: view.theme
                            size: 26
                            icon: "menu"
                            label: "Menu"
                            keys: "M"
                            onClicked: {
                                view.clearKeyNav();
                                view.menuStack = [];
                                view.menuSelectedIndex = -1;
                                view.menuKeyNav = false;
                                view.menuTargetItem = appRow.modelData;
                            }
                        }

                        NotchIconButton {
                            theme: view.theme
                            size: 26
                            icon: "close"
                            label: appRow.quitArmed ? "Confirm quit" : "Quit"
                            keys: "K"
                            tone: "danger"
                            armed: appRow.quitArmed
                            onClicked: appRow.triggerQuit()
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: SystemTray.items.values.length === 0
                    text: "No background tray apps running"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                }
            }

            UiScrollbar {
                theme: view.theme
                target: trayAppsList
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 6
                anchors.bottomMargin: 6
            }
        }
    }

    // =========================================================================
    // VIEW 2: IN-PANEL NATIVE SNI DBUSMENU
    // (The panel header provides `<` Back and the app/submenu title.)
    // =========================================================================
    Item {
        anchors.fill: parent
        visible: view.menuTargetItem !== null

        Rectangle {
            anchors.fill: parent
            radius: 6
            color: theme.sectionFill
            readonly property bool uiSection: true

            ListView {
                id: trayMenuList
                anchors.fill: parent
                anchors.margins: 6
                model: activeMenuOpener.children
                clip: true
                spacing: 3
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: mEntryWrap
                    required property var modelData
                    required property int index
                    readonly property bool kbdFocused: view.menuKeyNav && view.menuSelectedIndex === index
                    readonly property bool uiCurrent: kbdFocused || (mEntryMouse.containsMouse && modelData.enabled)
                    width: ListView.view.width
                    height: modelData.isSeparator ? 9 : 30

                    Rectangle {
                        visible: mEntryWrap.modelData.isSeparator
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        height: 1
                        color: theme.softTrack
                    }

                    Rectangle {
                        visible: !mEntryWrap.modelData.isSeparator
                        anchors.fill: parent
                        radius: 6
                        opacity: mEntryWrap.modelData.enabled ? 1.0 : 0.5
                        scale: (mEntryWrap.modelData.enabled && mEntryMouse.pressed) ? 0.98 : 1.0
                        color: (mEntryWrap.kbdFocused || (mEntryMouse.containsMouse && mEntryWrap.modelData.enabled))
                            ? theme.sectionCurrent : theme.softClear
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            visible: mEntryWrap.modelData.enabled && mEntryMouse.pressed
                            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                        }

                        // 2px left focus bar (entry `interaction-states`).
                        Rectangle {
                            visible: mEntryWrap.kbdFocused
                            x: 0
                            anchors.verticalCenter: parent.verticalCenter
                            width: 2
                            height: Math.min(20, Math.max(12, parent.height * 0.48))
                            radius: 1
                            color: theme.accent
                        }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - (mEntryWrap.modelData.hasChildren ? 24 : 0)
                                text: view.cleanLabel(mEntryWrap.modelData.text)
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontBody
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            UiIcon {
                                visible: mEntryWrap.modelData.hasChildren
                                anchors.verticalCenter: parent.verticalCenter
                                theme: view.theme
                                name: "chevron_right"
                                size: 16
                                color: (mEntryWrap.kbdFocused || (mEntryMouse.containsMouse && mEntryWrap.modelData.enabled))
                                    ? theme.fg : theme.fgMuted
                            }
                        }

                        MouseArea {
                            id: mEntryMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: mEntryWrap.modelData.enabled
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onPositionChanged: mouse => {
                                const p = mapToItem(view, mouse.x, mouse.y);
                                view.notePointerMove(p.x, p.y);
                            }
                            onClicked: {
                                view.clearKeyNav();
                                const entry = mEntryWrap.modelData;
                                if (entry.hasChildren) {
                                    view.menuStack = view.menuStack.concat([entry]);
                                    view.menuSelectedIndex = -1;
                                    view.menuKeyNav = false;
                                } else {
                                    entry.triggered();
                                    view.resetState();
                                }
                            }
                        }
                    }
                }
            }

            UiScrollbar {
                theme: view.theme
                target: trayMenuList
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 6
                anchors.bottomMargin: 6
            }
        }
    }
}
