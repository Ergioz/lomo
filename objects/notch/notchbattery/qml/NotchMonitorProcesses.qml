// Bento Cockpit Monitor detail view for CPU, GPU, and RAM:
//   - Metric Hero Card with live rolling sparkline (CPU/GPU) or segmented
//     App / Cache / Free bar (RAM).
//   - Grouped / PIDs toggle + Refresh pill.
//   - Scrollable top-15 process list with 2-click hover Terminate (SIGTERM).
import QtQuick
import QtQuick.Shapes
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var theme
    required property string metric       // "cpu" | "gpu" | "ram"
    required property var sysStats
    required property var monitorDetail
    property var cpuHistory: [0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1]
    property var gpuHistory: [0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05]
    property bool loading: false
    property bool grouped: true

    signal groupedToggled(bool grouped)
    signal refreshRequested()
    signal killProcessRequested(int pid)
    signal focusRestoreRequested()

    // Pid whose Kill is armed (second press confirms); -1 when none. A pid, not
    // a row number: the list re-sorts every poll and a row index would then
    // point at another process.
    NotchArm { id: killArm }
    readonly property int confirmKillPid: killArm.armed ? parseInt(killArm.target) : -1
    // :focus-visible rule (entry `interaction-states`): no keyboard focus bar on open.
    property int selectedIndex: -1
    property bool keyNav: false
    property point lastPointerPos: Qt.point(-1, -1)
    // Focus follows the process, not the row number: the list re-sorts every poll.
    property int selectedPid: -1

    function clearKeyNav() {
        if (keyNav || selectedIndex >= 0) {
            keyNav = false;
            selectedIndex = -1;
            selectedPid = -1;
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
    property string searchQuery: ""
    // Preserve scroll position across live polls; freeze row order while dragging/scrolling.
    property real savedScrollY: 0
    property bool restoringScroll: false
    property var frozenItems: []
    readonly property bool scrollHeld: procScrollbar.dragging || procListView.moving
    onScrollHeldChanged: {
        if (scrollHeld) frozenItems = filteredItems;
        else restoreScrollSoon();
    }
    readonly property var displayItems: scrollHeld ? frozenItems : filteredItems

    function restoreScrollSoon() {
        if (savedScrollY <= 0) return;
        restoringScroll = true;
        Qt.callLater(() => {
            if (!procListView) { restoringScroll = false; return; }
            const maxY = Math.max(0, procListView.contentHeight - procListView.height);
            procListView.contentY = Math.min(savedScrollY, maxY);
            restoringScroll = false;
        });
    }

    onMetricChanged: {
        killArm.disarm();
        selectedIndex = -1;
        keyNav = false;
        selectedPid = -1;
        searchQuery = "";
        savedScrollY = 0;
        procListView.contentY = 0;
    }

    onSearchQueryChanged: {
        savedScrollY = 0;
        if (procListView) procListView.contentY = 0;
    }

    onFilteredItemsChanged: {
        if (!scrollHeld) restoreScrollSoon();
        if (selectedPid < 0) return;
        const i = NotchFormat.indexByKey(filteredItems, "pid", selectedPid);
        if (i >= 0) {
            if (selectedIndex !== i) selectedIndex = i;
            return;
        }
        selectedPid = -1;
        selectedIndex = Math.min(selectedIndex, Math.max(0, filteredItems.length - 1));
    }

    // Any change of the focused row (keys, mouse, search reset) re-reads the pid it lands on.
    onSelectedIndexChanged: {
        const it = (selectedIndex >= 0 && selectedIndex < filteredItems.length) ? filteredItems[selectedIndex] : null;
        selectedPid = (it && it.pid !== undefined && it.pid !== null) ? it.pid : -1;
    }

    function selectIndex(i) {
        selectedIndex = i;
    }

    readonly property bool searchFocused: procSearchInput.inputActiveFocus
    readonly property var selectedItem: (selectedIndex >= 0 && selectedIndex < filteredItems.length)
        ? filteredItems[selectedIndex] : null
    readonly property bool selectedKillable: selectedItem !== null && selectedItem.pid !== undefined
        && selectedItem.pid !== null && selectedItem.pid > 1

    // Shortcut rows for the current state: search focus, armed kill, or the list.
    readonly property var hintRows: {
        if (searchFocused) return NotchFormat.searchHintRows("Back");
        if (confirmKillPid > 0) {
            return [[{ key: "K/↵", label: "Confirm kill" }, { key: "Esc", label: "Cancel" }]];
        }
        const first = [];
        if (filteredItems.length > 1) first.push({ key: "↑↓", label: "Move" });
        if (selectedKillable) first.push({ key: "K/↵", label: "Kill" });
        first.push({ key: "/", label: "Search" });
        const second = [];
        if (metric === "cpu" || metric === "ram") second.push({ key: "G", label: "Group" });
        second.push({ key: "R", label: "Refresh" }, { key: "Esc", label: "Back" });
        return [first, second];
    }

    function disarmKill() {
        killArm.disarm();
    }

    function handleEscape() {
        if (confirmKillPid > 0) {
            disarmKill();
            return true;
        }
        return false;
    }

    function handleKeyPressed(event) {
        if (procSearchInput.inputActiveFocus) return false;
        const k = event.key;
        // One-shot keys act once: a held K must not arm and then confirm a kill.
        if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;
        const isKillKey = (k === Qt.Key_K || k === Qt.Key_Delete || k === Qt.Key_Return || k === Qt.Key_Enter);
        if (!isKillKey) disarmKill();
        if (k === Qt.Key_R) {
            refreshRequested();
            return true;
        }
        if (k === Qt.Key_G && (metric === "cpu" || metric === "ram")) {
            groupedToggled(!grouped);
            return true;
        }
        if (k === Qt.Key_Slash) {
            procSearchInput.focusField();
            return true;
        }
        const count = filteredItems.length;
        if (k === Qt.Key_Up && (count === 0 || selectedIndex === 0)) {
            keyNav = false;
            selectedIndex = -1;
            procSearchInput.focusField();
            return true;
        }
        if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
            keyNav = true;
            if (selectedIndex < 0) selectIndex((k === Qt.Key_Down) ? 0 : (count - 1));
            else selectIndex((k === Qt.Key_Down) ? (selectedIndex + 1) % count : Math.max(0, selectedIndex - 1));
            procListView.positionViewAtIndex(selectedIndex, ListView.Contain);
            return true;
        }
        if (isKillKey && selectedKillable) {
            if (killArm.press(selectedItem.pid, "kill", false)) killProcessRequested(selectedItem.pid);
            return true;
        }
        return false;
    }

    readonly property var procItems: (monitorDetail && monitorDetail.metric === metric && monitorDetail.items)
        ? monitorDetail.items : []

    readonly property var filteredItems: {
        const q = (searchQuery || "").trim().toLowerCase();
        if (!q) return procItems;
        const out = [];
        for (let i = 0; i < procItems.length; i++) {
            const it = procItems[i];
            const nm = (it.name || "").toLowerCase();
            const dt = (it.detail || "").toLowerCase();
            if (nm.indexOf(q) >= 0 || dt.indexOf(q) >= 0) out.push(it);
        }
        return out;
    }

    readonly property var heroMeta: {
        if (metric === "cpu") {
            const c = sysStats.cpu || {};
            const f = c.freqGhz !== null && c.freqGhz !== undefined ? Number(c.freqGhz).toFixed(1) + " GHz" : "";
            const t = c.tempC !== null && c.tempC !== undefined ? Math.round(c.tempC) + "°C" : "";
            return {
                primary: (c.percent || 0) + "%",
                secondary: [f, t, "load " + Number(c.load1 || 0).toFixed(1)].filter(Boolean).join(" · ")
            };
        }
        if (metric === "ram") {
            const r = sysStats.ram || {};
            return {
                primary: Number(r.usedGb || 0).toFixed(1) + " GB",
                secondary: "of " + Math.round(r.totalGb || 0) + " GB · Swap " + Number(r.swapUsedGb || 0).toFixed(1) + " GB"
            };
        }
        const g = sysStats.gpu || {};
        return {
            primary: (g.available && g.percent !== null && g.percent !== undefined)
                ? g.percent + "%" : (g.available ? "Active" : "—"),
            secondary: (g.name || "GPU") + (g.tempC !== null && g.tempC !== undefined ? " · " + Math.round(g.tempC) + "°C" : "")
        };
    }

    Column {
        anchors.fill: parent
        spacing: 8

        // Metric Hero Summary Card
        Rectangle {
            width: parent.width
            height: 62
            radius: 12
            color: theme.softCard

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: heroRight.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Row {
                    spacing: 6

                    Text {
                        id: heroPrimaryTxt
                        text: view.heroMeta.primary
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 20
                        font.weight: Font.Bold
                    }

                    Text {
                        anchors.baseline: heroPrimaryTxt.baseline
                        text: view.metric.toUpperCase() // audit-ok: CPU, GPU, RAM acronyms
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0
                    }
                }

                Text {
                    width: parent.width
                    text: view.heroMeta.secondary
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    elide: Text.ElideRight
                }
            }

            // Right telemetry visual: live sparkline (CPU/GPU) or segmented RAM bar
            Item {
                id: heroRight
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: view.metric === "ram" ? 124 : 74
                height: 40

                // Live Flat-Fill Sparkline (CPU/GPU), matching UiCharts (no gradient)
                Item {
                    id: sparkPlot
                    visible: view.metric === "cpu" || view.metric === "gpu"
                    anchors.fill: parent
                    readonly property var samples: view.metric === "cpu" ? view.cpuHistory : view.gpuHistory
                    readonly property var pts: {
                        const vals = samples || [];
                        const n = vals.length;
                        if (n < 2) return [];
                        const padY = 3;
                        const usableH = Math.max(4, height - padY * 2);
                        const step = width / (n - 1);
                        const out = [];
                        for (let i = 0; i < n; i++) {
                            const v = Math.min(1, Math.max(0.04, Number(vals[i] || 0)));
                            out.push(Qt.point(i * step, height - padY - v * usableH));
                        }
                        return out;
                    }

                    Shape {
                        anchors.fill: parent
                        antialiasing: true
                        preferredRendererType: Shape.CurveRenderer

                        ShapePath {
                            strokeColor: "transparent"
                            fillColor: theme.withAlpha(theme.accent, 0.14)
                            PathPolyline {
                                path: sparkPlot.pts.length > 1 ? sparkPlot.pts.concat([
                                    Qt.point(sparkPlot.width, sparkPlot.height),
                                    Qt.point(0, sparkPlot.height)
                                ]) : []
                            }
                        }

                        ShapePath {
                            fillColor: "transparent"
                            strokeColor: theme.accent
                            strokeWidth: 2
                            capStyle: ShapePath.RoundCap
                            joinStyle: ShapePath.RoundJoin
                            PathPolyline { path: sparkPlot.pts }
                        }
                    }
                }

                Column {
                    visible: view.metric === "ram"
                    anchors.fill: parent
                    anchors.topMargin: 8
                    spacing: 6

                    Rectangle {
                        id: ramBarTrack
                        width: parent.width
                        height: 6
                        radius: 3
                        color: theme.softTrack
                        clip: true

                        readonly property real totalGb: Math.max(0.1, Number(view.sysStats.ram ? view.sysStats.ram.totalGb : 1))
                        readonly property real appFrac: Math.min(1, Math.max(0, Number(view.sysStats.ram ? view.sysStats.ram.usedGb : 0) / totalGb))
                        readonly property real cacheFrac: Math.min(1 - appFrac, Math.max(0, Number(view.sysStats.ram ? view.sysStats.ram.cacheGb : 0) / totalGb))

                        Rectangle {
                            x: 0
                            width: ramBarTrack.width * (ramBarTrack.appFrac + ramBarTrack.cacheFrac)
                            height: 6
                            radius: 3
                            color: theme.secondary
                            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        }
                        Rectangle {
                            x: 0
                            width: ramBarTrack.width * ramBarTrack.appFrac
                            height: 6
                            radius: 3
                            color: theme.accent
                            Behavior on width { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
                        }
                    }

                    Row {
                        spacing: 6
                        Row {
                            spacing: 4
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: theme.accent }
                            Text { text: "App"; color: theme.fgMuted; font.family: theme.uiFontFamily; font.pixelSize: NotchMetrics.fontMicro }
                        }
                        Row {
                            spacing: 4
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: theme.secondary }
                            Text { text: "Cache"; color: theme.fgMuted; font.family: theme.uiFontFamily; font.pixelSize: NotchMetrics.fontMicro }
                        }
                        Row {
                            spacing: 4
                            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: theme.softTrack }
                            Text { text: "Free"; color: theme.fgMuted; font.family: theme.uiFontFamily; font.pixelSize: NotchMetrics.fontMicro }
                        }
                    }
                }
            }
        }

        // Spotlight Search + Grouped/PIDs toggle + Refresh
        Item {
            width: parent.width
            height: 26

            UiTextField {
                id: procSearchInput
                anchors.left: parent.left
                anchors.right: rightCtrls.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                dense: true
                icon: "search"
                shortcutKey: "/"
                placeholder: "Spotlight: search process..."
                text: view.searchQuery
                onTextChanged: {
                    view.searchQuery = text;
                    view.selectedIndex = -1;
                    view.keyNav = false;
                    view.disarmKill();
                }
                onEscaped: {
                    clearFocus();
                    view.focusRestoreRequested();
                }
                onDownPressed: {
                    clearFocus();
                    view.keyNav = view.filteredItems.length > 0;
                    view.selectedIndex = view.filteredItems.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
                onAccepted: {
                    clearFocus();
                    view.keyNav = view.filteredItems.length > 0;
                    view.selectedIndex = view.filteredItems.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
            }

            Row {
                id: rightCtrls
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                NotchIconButton {
                    visible: view.metric === "cpu" || view.metric === "ram"
                    theme: view.theme
                    size: 26
                    icon: "menu"
                    label: view.grouped ? "Show individual PIDs" : "Group by name"
                    keys: "G"
                    tone: "accent"
                    toggled: view.grouped
                    onClicked: view.groupedToggled(!view.grouped)
                }

                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "refresh"
                    label: "Refresh"
                    keys: "R"
                    tone: view.loading ? "accent" : "muted"
                    onClicked: view.refreshRequested()
                }
            }
        }

        // Scrollable Bento Process List
        Rectangle {
            width: parent.width
            height: parent.height - 62 - 26 - 16
            radius: 12
            color: theme.softCard

            ListView {
                id: procListView
                anchors.fill: parent
                anchors.margins: 6
                model: view.displayItems
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds
                onContentYChanged: {
                    if (!view.restoringScroll && (moving || procScrollbar.dragging || contentY > 0)) {
                        view.savedScrollY = contentY;
                    }
                }

                delegate: Rectangle {
                    id: pRow
                    required property var modelData
                    required property int index
                    readonly property bool confirming: modelData.pid !== undefined && view.confirmKillPid === modelData.pid
                    readonly property bool hasPid: modelData.pid !== undefined && modelData.pid !== null && modelData.pid > 1
                    readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index
                    readonly property bool rowHovered: pRowMouse.containsMouse || killBtnMouse.containsMouse || kbdFocused

                    width: ListView.view.width
                    height: 38
                    radius: 6
                    color: rowHovered ? theme.softHover : theme.softClear
                    Behavior on color { ColorAnimation { duration: 120 } }

                    // Proportional background heat fill
                    Rectangle {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        width: parent.width * Math.min(1, Math.max(0, pRow.modelData.ratio || 0))
                        radius: 6
                        color: theme.softAccent
                        opacity: 0.45
                        Behavior on width { NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
                    }

                    // 2px left focus bar (entry `interaction-states`).
                    Rectangle {
                        visible: pRow.kbdFocused || pRow.confirming
                        x: 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: Math.min(20, Math.max(12, parent.height * 0.48))
                        radius: 1
                        color: pRow.confirming ? theme.danger : theme.accent
                    }

                    MouseArea {
                        id: pRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                        onPositionChanged: mouse => {
                            const p = mapToItem(view, mouse.x, mouse.y);
                            view.notePointerMove(p.x, p.y);
                        }
                    }

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.right: pRight.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0

                        Text {
                            width: parent.width
                            text: pRow.modelData.name || ""
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: Font.DemiBold
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: pRow.modelData.detail || ""
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                            elide: Text.ElideRight
                        }
                    }

                    Row {
                        id: pRight
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: pRow.modelData.value || ""
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            font.weight: Font.Bold
                        }

                        // 2-click hover Terminate button
                        Rectangle {
                            id: killBtn
                            visible: pRow.hasPid && (pRow.rowHovered || pRow.confirming)
                            anchors.verticalCenter: parent.verticalCenter
                            width: pRow.confirming ? 44 : 22
                            height: 22
                            radius: 4
                            scale: killBtnMouse.pressed ? 0.98 : 1.0
                            color: pRow.confirming ? theme.softDangerFill : theme.softDanger
                            Behavior on width { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                            Rectangle {
                                anchors.fill: parent
                                radius: 4
                                visible: killBtnMouse.pressed
                                color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                            }

                            Text {
                                visible: pRow.confirming
                                anchors.centerIn: parent
                                text: "Kill?"
                                color: theme.danger
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontMicro
                                font.weight: Font.Bold
                            }

                            UiIcon {
                                visible: !pRow.confirming
                                anchors.centerIn: parent
                                theme: view.theme
                                name: "close"
                                color: theme.danger
                                size: 16
                            }

                            property bool tipShown: false
                            readonly property bool wantTip: !pRow.confirming && killBtnMouse.containsMouse
                            onWantTipChanged: {
                                killTipWait.stop();
                                if (!wantTip) tipShown = false;
                                else killTipWait.start();
                            }
                            Timer {
                                id: killTipWait
                                interval: 500
                                onTriggered: killBtn.tipShown = killBtn.wantTip
                            }
                            UiTooltip {
                                theme: view.theme
                                shown: killBtn.tipShown && killBtn.wantTip
                                label: "Terminate"
                                keys: "K"
                                anchorX: 0
                                anchorY: 0
                                anchorW: killBtn.width
                                anchorH: killBtn.height
                            }

                            MouseArea {
                                id: killBtnMouse
                                // 24 px hit area around the 22 px button.
                                anchors.fill: parent
                                anchors.margins: -1
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                // The pointer leaving the button cancels a pointer-armed kill.
                                onContainsMouseChanged: if (!containsMouse) killArm.pointerLeft(pRow.modelData.pid)
                                onClicked: {
                                    const pid = pRow.modelData.pid;
                                    view.selectIndex(pRow.index);
                                    if (killArm.press(pid, "kill", true)) view.killProcessRequested(pid);
                                }
                            }
                        }
                    }
                }
            }

            UiScrollbar {
                id: procScrollbar
                theme: view.theme
                target: procListView
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 6
                anchors.bottomMargin: 6
            }

            Text {
                anchors.centerIn: parent
                visible: view.filteredItems.length === 0
                text: view.loading
                    ? "Collecting telemetry..."
                    : (view.searchQuery
                        ? "No matching processes"
                        : (view.metric === "gpu"
                            ? "No active DRM GPU clients"
                            : "No processes available"))
                color: theme.fgMuted
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontBody
            }
        }
    }
}
