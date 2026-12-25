// Proportional Breakdown Bar Monitor detail view for Disk:
//   - Strictly normalized top-4 proportional segmented bar (never overflows)
//     + bounded 3-column dot legend.
//   - UiTextField search + Dirs / Files pills + Refresh NotchIconButton.
//   - Scrollable table with recursive folder drill-down, UiScrollbar, and hover Thunar open.
import QtQuick
import Quickshell
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var theme
    required property var sysStats
    required property var monitorDetail
    property string diskPath: "~"

    signal diskPathSelected(string path)
    signal refreshRequested()
    signal focusRestoreRequested()

    property string diskTab: "folders" // "folders" | "files"
    property string searchQuery: ""
    // :focus-visible rule (entry `interaction-states`): no keyboard focus bar on open.
    property int selectedIndex: -1
    property bool keyNav: false
    property point lastPointerPos: Qt.point(-1, -1)
    onDiskPathChanged: {
        searchQuery = "";
        selectedIndex = -1;
        keyNav = false;
    }

    function clearKeyNav() {
        if (keyNav || selectedIndex >= 0) {
            keyNav = false;
            selectedIndex = -1;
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

    readonly property var selectedItem: (selectedIndex >= 0 && selectedIndex < filteredDiskItems.length)
        ? filteredDiskItems[selectedIndex] : null

    // Shortcut rows for the current state: search focus, folder or file tab, path depth.
    readonly property var hintRows: {
        if (diskSearchInput.inputActiveFocus) return NotchFormat.searchHintRows("Back");
        const it = selectedItem;
        const first = [];
        if (filteredDiskItems.length > 1) first.push({ key: "↑↓", label: "Move" });
        if (diskTab === "folders" && it && it.isDir && it.path) first.push({ key: "↵/→", label: "Open" });
        if (diskPath && diskPath !== "~") first.push({ key: "⌫/←", label: "Up" });
        if (it && it.path) first.push({ key: "O", label: "Thunar" });
        const second = [{ key: "1-2", label: "View" }, { key: "/", label: "Filter" },
                        { key: "R", label: "Refresh" }, { key: "Esc", label: "Back" }];
        return first.length > 0 ? [first, second] : [second];
    }

    function handleKeyPressed(event) {
        if (diskSearchInput.inputActiveFocus) return false;
        const k = event.key;
        // One-shot keys act once (O would open a Thunar window per repeat).
        if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;
        if (k === Qt.Key_R) { refreshRequested(); return true; }
        if (k === Qt.Key_Slash) { diskSearchInput.focusField(); return true; }
        if (k === Qt.Key_1) { diskTab = "folders"; selectedIndex = -1; keyNav = false; return true; }
        if (k === Qt.Key_2) { diskTab = "files"; selectedIndex = -1; keyNav = false; return true; }
        if (k === Qt.Key_Tab) {
            diskTab = (diskTab === "folders") ? "files" : "folders";
            selectedIndex = filteredDiskItems.length > 0 ? 0 : -1;
            keyNav = filteredDiskItems.length > 0;
            return true;
        }
        if (k === Qt.Key_Backspace || k === Qt.Key_Left) {
            if (diskPath && diskPath !== "~") {
                const idx = diskPath.lastIndexOf("/");
                diskPathSelected(idx > 0 ? diskPath.slice(0, idx) : "~");
                return true;
            }
        }
        const count = filteredDiskItems.length;
        if (k === Qt.Key_Up && (count === 0 || selectedIndex === 0)) {
            keyNav = false;
            selectedIndex = -1;
            diskSearchInput.focusField();
            return true;
        }
        if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
            keyNav = true;
            if (selectedIndex < 0) selectedIndex = (k === Qt.Key_Down) ? 0 : (count - 1);
            else selectedIndex = (k === Qt.Key_Down) ? (selectedIndex + 1) % count : Math.max(0, selectedIndex - 1);
            diskListView.positionViewAtIndex(selectedIndex, ListView.Contain);
            return true;
        }
        if (count > 0 && selectedIndex >= 0 && selectedIndex < count) {
            const it = filteredDiskItems[selectedIndex];
            if ((k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Right) && diskTab === "folders" && it.isDir && it.path) {
                diskPathSelected(it.path);
                return true;
            }
            if (k === Qt.Key_O && it.path) {
                openInThunar(it.path);
                return true;
            }
        }
        return false;
    }

    readonly property var diskFolders: (monitorDetail && monitorDetail.metric === "disk" && monitorDetail.items)
        ? monitorDetail.items : []
    readonly property var diskFiles: (monitorDetail && monitorDetail.metric === "disk" && monitorDetail.files)
        ? monitorDetail.files : []
    readonly property var activeDiskItems: diskTab === "folders" ? diskFolders : diskFiles
    readonly property var filteredDiskItems: {
        const q = (searchQuery || "").trim().toLowerCase();
        if (!q) return activeDiskItems;
        const out = [];
        for (let i = 0; i < activeDiskItems.length; i++) {
            if ((activeDiskItems[i].name || "").toLowerCase().indexOf(q) >= 0) {
                out.push(activeDiskItems[i]);
            }
        }
        return out;
    }
    readonly property bool diskScanning: !!(monitorDetail && monitorDetail.metric === "disk" && monitorDetail.scanning)

    readonly property string totalStatLabel: (monitorDetail && monitorDetail.totalLabel)
        ? monitorDetail.totalLabel
        : (sysStats.disk ? Math.round(sysStats.disk.usedGb || 0) + " GB" : "—")

    // Real-proportion cumulative segments against the full directory/file total (not stretched to 100%).
    readonly property var proportionalSegments: {
        const all = activeDiskItems;
        if (all.length === 0) return [];
        let fullTotal = 0;
        for (let i = 0; i < all.length; i++) {
            fullTotal += Math.max(0, Number(all[i].bytes || 0));
        }
        const list = all.slice(0, 4);
        let topTotal = 0;
        for (let i = 0; i < list.length; i++) {
            topTotal += Math.max(1, Number(list[i].bytes || 0));
        }
        const denom = Math.max(fullTotal, topTotal, 1);
        const colors = [theme.accent, theme.secondary, theme.success, theme.warning];
        const out = [];
        let cum = 0;
        for (let i = 0; i < list.length; i++) {
            const bytes = Math.max(1, Number(list[i].bytes || 0));
            const w = bytes / denom;
            cum += w;
            out.push({
                name: list[i].name || "",
                value: list[i].value || "",
                weight: w,
                cumWeight: Math.min(1, cum),
                color: colors[i % colors.length]
            });
        }
        return out;
    }

    function openInThunar(displayPath) {
        const home = Quickshell.env("HOME") || "";
        const realPath = displayPath.startsWith("~/")
            ? (home + "/" + displayPath.slice(2))
            : (displayPath === "~" ? home : displayPath);
        if (realPath && !RuntimeMode.preview) {
            Quickshell.execDetached(["thunar", realPath]);
        }
    }

    component MiniPill: Rectangle {
        id: mp
        property string label: ""
        property bool active: false
        property int pillHeight: 22
        signal clicked()

        width: mpLabel.implicitWidth + 16
        height: pillHeight
        radius: 6
        scale: mpMouse.pressed ? 0.98 : 1.0
        color: active ? (mpMouse.containsMouse ? theme.softAccentFill : theme.softAccent) : (mpMouse.containsMouse ? theme.softHover : theme.softCard)

        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 120 } }

        Rectangle {
            anchors.fill: parent
            radius: 6
            visible: mpMouse.pressed
            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
        }

        Text {
            id: mpLabel
            anchors.centerIn: parent
            text: mp.label
            color: mp.active ? theme.accent : (mpMouse.containsMouse ? theme.fg : theme.fgMuted)
            font.family: theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontBody
            font.weight: mp.active ? Font.DemiBold : Font.Medium
        }

        MouseArea {
            id: mpMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: mp.clicked()
        }
    }

    Column {
        anchors.fill: parent
        spacing: 8

        // Proportional Segmented Storage Card
        Rectangle {
            width: parent.width
            height: 82
            radius: 12
            color: theme.softCard

            Column {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 8
                anchors.bottomMargin: 8
                spacing: 6

                Item {
                    width: parent.width
                    height: 16

                    Text {
                        anchors.left: parent.left
                        anchors.right: diskTotalTxt.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Storage · " + (view.diskPath || "~")
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0
                        elide: Text.ElideMiddle
                    }

                    Text {
                        id: diskTotalTxt
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        text: view.totalStatLabel
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: Font.Bold
                    }
                }

                // Continuous stacked proportional bar (matching the RAM bar in NotchMonitorProcesses)
                Rectangle {
                    id: propBar
                    width: parent.width
                    height: 6
                    radius: 3
                    color: theme.softTrack
                    clip: true

                    Repeater {
                        model: view.proportionalSegments
                        delegate: Rectangle {
                            required property var modelData
                            required property int index
                            x: 0
                            z: view.proportionalSegments.length - index
                            width: propBar.width * modelData.cumWeight
                            height: 6
                            radius: 3
                            color: modelData.color
                            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        }
                    }
                }

                // 2x2 dot legend showing every bar color with its actual size
                Grid {
                    width: parent.width
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 4

                    Repeater {
                        model: view.proportionalSegments
                        delegate: Item {
                            required property var modelData
                            width: Math.floor((parent.width - 12) / 2)
                            height: 14

                            Rectangle {
                                id: legDot
                                anchors.left: parent.left
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6
                                height: 6
                                radius: 3
                                color: modelData.color
                            }

                            Text {
                                anchors.left: legDot.right
                                anchors.leftMargin: 4
                                anchors.right: legVal.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.name
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontMicro
                                elide: Text.ElideRight
                            }

                            Text {
                                id: legVal
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: modelData.value
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontMicro
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                }
            }
        }

        // Spotlight filter + Folders / Files toggle + Refresh
        Item {
            width: parent.width
            height: 26

            UiTextField {
                id: diskSearchInput
                anchors.left: parent.left
                anchors.right: diskControls.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                dense: true
                icon: "search"
                shortcutKey: "/"
                placeholder: "Filter in " + (view.diskPath || "~") + "..."
                text: view.searchQuery
                onTextChanged: {
                    view.searchQuery = text;
                    view.selectedIndex = -1;
                    view.keyNav = false;
                }
                onEscaped: {
                    clearFocus();
                    view.focusRestoreRequested();
                }
                onDownPressed: {
                    clearFocus();
                    view.keyNav = view.filteredDiskItems.length > 0;
                    view.selectedIndex = view.filteredDiskItems.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
                onAccepted: {
                    clearFocus();
                    view.keyNav = view.filteredDiskItems.length > 0;
                    view.selectedIndex = view.filteredDiskItems.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
            }

            Row {
                id: diskControls
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "folder"
                    label: "Folders"
                    keys: "1"
                    toggled: view.diskTab === "folders"
                    onClicked: {
                        view.clearKeyNav();
                        view.diskTab = "folders";
                    }
                }
                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "description"
                    label: "Files"
                    keys: "2"
                    toggled: view.diskTab === "files"
                    onClicked: {
                        view.clearKeyNav();
                        view.diskTab = "files";
                    }
                }
                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "refresh"
                    label: "Refresh"
                    keys: "R"
                    tone: view.diskScanning ? "accent" : "muted"
                    onClicked: view.refreshRequested()
                }
            }
        }

        // Quick-Chips (jump straight to heavy home paths or breadcrumbs)
        Row {
            width: parent.width
            height: 22
            spacing: 4

            Repeater {
                model: [
                    { label: "~", path: "~" },
                    { label: "Code", path: "~/Code" },
                    { label: ".cache", path: "~/.cache" },
                    { label: "Downloads", path: "~/Downloads" }
                ]
                delegate: MiniPill {
                    required property var modelData
                    label: modelData.label
                    active: view.diskPath === modelData.path
                    onClicked: view.diskPathSelected(modelData.path)
                }
            }
        }

        // Scrollable Dense Table for Folders (drill-down + Thunar) / Files
        Rectangle {
            width: parent.width
            height: parent.height - 82 - 26 - 22 - 24
            radius: 12
            color: theme.softCard

            ListView {
                id: diskListView
                anchors.fill: parent
                anchors.margins: 6
                model: view.filteredDiskItems
                clip: true
                spacing: 0
                boundsBehavior: Flickable.StopAtBounds

                delegate: Item {
                    id: dRow
                    required property var modelData
                    required property int index
                    readonly property bool isFolder: view.diskTab === "folders" && !!modelData.isDir
                    readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index
                    readonly property bool rowHovered: dRowMouse.containsMouse || openBtnMouse.containsMouse || kbdFocused

                    width: ListView.view.width
                    height: 30

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        scale: (dRow.isFolder && dRowMouse.pressed) ? 0.98 : 1.0
                        color: dRow.rowHovered ? theme.softHover : theme.softClear
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 120 } }

                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            visible: dRow.isFolder && dRowMouse.pressed
                            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                        }
                    }

                    // 2px left focus bar (entry `interaction-states`).
                    Rectangle {
                        visible: dRow.kbdFocused
                        x: 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: Math.min(20, Math.max(12, parent.height * 0.48))
                        radius: 1
                        color: theme.accent
                    }

                    // Declared BEFORE dRightRow so the Thunar open button stacks above and receives clicks.
                    MouseArea {
                        id: dRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: dRow.isFolder ? Qt.LeftButton : Qt.NoButton
                        cursorShape: dRow.isFolder ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onPositionChanged: mouse => {
                            const p = mapToItem(view, mouse.x, mouse.y);
                            view.notePointerMove(p.x, p.y);
                        }
                        onClicked: {
                            view.clearKeyNav();
                            if (dRow.isFolder && dRow.modelData.path) {
                                view.diskPathSelected(dRow.modelData.path);
                            }
                        }
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 132
                        spacing: 6

                        UiIcon {
                            visible: dRow.isFolder
                            anchors.verticalCenter: parent.verticalCenter
                            theme: view.theme
                            name: "folder"
                            color: theme.accent
                            size: 16
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - (dRow.isFolder ? 22 : 0)
                            text: dRow.modelData.name || ""
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: dRow.isFolder ? Font.DemiBold : Font.Medium
                            elide: Text.ElideRight
                        }
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 144
                        anchors.right: dRightRow.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: dRow.modelData.detail || ""
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontMicro
                        elide: Text.ElideMiddle
                    }

                    Row {
                        id: dRightRow
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: dRow.modelData.value || ""
                            color: dRow.isFolder ? theme.accent : theme.secondary
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: Font.Bold
                        }

                        // Open folder in Thunar on hover/focus (stacks above dRowMouse)
                        Rectangle {
                            id: openBtn
                            visible: dRow.isFolder && dRow.rowHovered
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22
                            radius: 4
                            scale: openBtnMouse.pressed ? 0.98 : 1.0
                            color: openBtnMouse.containsMouse ? theme.softAccentFill : theme.softAccent
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            Rectangle {
                                anchors.fill: parent
                                radius: 4
                                visible: openBtnMouse.pressed
                                color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                            }

                            UiIcon {
                                anchors.centerIn: parent
                                theme: view.theme
                                name: "open_in_new"
                                color: theme.accent
                                size: 16
                            }

                            property bool tipShown: false
                            readonly property bool wantTip: openBtnMouse.containsMouse
                            onWantTipChanged: {
                                openTipWait.stop();
                                if (!wantTip) tipShown = false;
                                else openTipWait.start();
                            }
                            Timer {
                                id: openTipWait
                                interval: 500
                                onTriggered: openBtn.tipShown = openBtn.wantTip
                            }
                            UiTooltip {
                                theme: view.theme
                                shown: openBtn.tipShown && openBtn.wantTip
                                label: "Open in Thunar"
                                keys: "O"
                                anchorX: 0
                                anchorY: 0
                                anchorW: openBtn.width
                                anchorH: openBtn.height
                            }

                            MouseArea {
                                id: openBtnMouse
                                // 24 px hit area around the 22 px button.
                                anchors.fill: parent
                                anchors.margins: -1
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: view.openInThunar(dRow.modelData.path || "~")
                            }
                        }
                    }

                    Rectangle {
                        visible: dRow.index < view.filteredDiskItems.length - 1
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        anchors.bottom: parent.bottom
                        height: 1
                        color: theme.softTrack
                        opacity: 0.4
                    }
                }
            }

            UiScrollbar {
                theme: view.theme
                target: diskListView
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 6
                anchors.bottomMargin: 6
            }

            Text {
                anchors.centerIn: parent
                visible: view.filteredDiskItems.length === 0
                text: view.diskScanning
                    ? "Indexing home storage..."
                    : (view.searchQuery
                        ? "No matching entries"
                        : (view.diskTab === "folders" ? "No subfolders here" : "No files here"))
                color: theme.fgMuted
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontBody
            }
        }
    }
}
