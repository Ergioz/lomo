// Systemd Services Inspector detail view for the Monitor tab:
//   - Hero summary card (active/total count + UiNotice + total RSS + UiSegmented All/On/Off filters).
//   - UiTextField spotlight search + Refresh NotchIconButton.
//   - Expandable service rows showing scope, RSS, uptime, PID, unit name,
//     description, and Start / Stop / Restart NotchIconButtons with tooltips.
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var theme
    required property var servicesDetail
    property bool loading: false

    signal refreshRequested()
    signal serviceActionRequested(string unit, string scope, string action)
    signal focusRestoreRequested()

    property string filterMode: "all" // "all" | "active" | "inactive"
    property string searchQuery: ""
    property string expandedUnit: ""
    // :focus-visible rule (entry `interaction-states`): no keyboard focus bar on open.
    property int selectedIndex: -1
    property bool keyNav: false
    property point lastPointerPos: Qt.point(-1, -1)
    // Focus follows the unit, not the row number: the list is rebuilt on every poll.
    property string selectedUnit: ""
    // Stop and restart interrupt a running service (NetworkManager, pipewire...),
    // so they take two steps: the first press arms (target = unit, action = stop|restart).
    NotchArm { id: armAction }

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

    readonly property var selectedService: (selectedIndex >= 0 && selectedIndex < filteredServices.length)
        ? filteredServices[selectedIndex] : null

    // Read from the list, not from `selectedService`: that binding may not have updated yet.
    onSelectedIndexChanged: {
        const svc = (selectedIndex >= 0 && selectedIndex < filteredServices.length) ? filteredServices[selectedIndex] : null;
        selectedUnit = svc ? svc.unit : "";
    }

    onFilteredServicesChanged: {
        if (selectedUnit === "") return;
        const i = NotchFormat.indexByKey(filteredServices, "unit", selectedUnit);
        if (i >= 0) {
            if (selectedIndex !== i) selectedIndex = i;
            return;
        }
        selectedUnit = "";
        selectedIndex = keyNav ? Math.min(selectedIndex, Math.max(0, filteredServices.length - 1)) : -1;
        if (filteredServices.length === 0) keyNav = false;
    }

    // Shortcut rows for the current state: search focus, collapsed or expanded unit.
    readonly property var hintRows: {
        if (svcSearchInput.inputActiveFocus) return NotchFormat.searchHintRows("Back");
        const svc = selectedService;
        const open = svc !== null && expandedUnit === svc.unit;
        const first = [];
        if (filteredServices.length > 1) first.push({ key: "↑↓", label: "Move" });
        if (svc) first.push({ key: "␣/↵", label: open ? "Collapse" : "Expand" });
        if (open) {
            if (armAction.armed) {
                // Only the key of the armed action confirms; the other one would re-arm.
                first.push({ key: armAction.action === "stop" ? "S" : "R", label: "Confirm " + armAction.action });
            } else {
                first.push({ key: "S", label: svc.active ? "Stop" : "Start" });
                if (svc.active) first.push({ key: "R", label: "Restart" });
            }
        } else {
            first.push({ key: "R", label: "Refresh" });
        }
        return [first, [{ key: "1-3", label: "Filter" }, { key: "/", label: "Search" },
                        { key: "⇥", label: "Cycle" }, { key: "Esc", label: armAction.armed ? "Cancel" : "Back" }]];
    }

    function disarm() {
        armAction.disarm();
    }

    // Start runs at once; stop and restart arm first and run on the second request.
    function requestAction(svc, action, byPointer) {
        if (!svc) return;
        const scope = svc.scope || "system";
        if (action === "start") {
            armAction.disarm();
            serviceActionRequested(svc.unit, scope, action);
            return;
        }
        if (armAction.press(svc.unit, action, byPointer)) serviceActionRequested(svc.unit, scope, action);
    }

    function handleEscape() {
        if (armAction.armed) {
            armAction.disarm();
            return true;
        }
        return false;
    }

    function handleKeyPressed(event) {
        if (svcSearchInput.inputActiveFocus) return false;
        const k = event.key;
        // One-shot keys act once (a held S would stop and start the unit in a loop).
        if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;
        if (k !== Qt.Key_S && k !== Qt.Key_R) disarm();
        if (k === Qt.Key_Slash) { svcSearchInput.focusField(); return true; }
        if (k === Qt.Key_1) { filterMode = "all"; selectedIndex = -1; keyNav = false; return true; }
        if (k === Qt.Key_2) { filterMode = "active"; selectedIndex = -1; keyNav = false; return true; }
        if (k === Qt.Key_3) { filterMode = "inactive"; selectedIndex = -1; keyNav = false; return true; }
        if (k === Qt.Key_Tab) {
            const order = ["all", "active", "inactive"];
            filterMode = order[(order.indexOf(filterMode) + 1) % order.length];
            keyNav = filteredServices.length > 0;
            selectedIndex = filteredServices.length > 0 ? 0 : -1;
            return true;
        }
        const count = filteredServices.length;
        if (k === Qt.Key_Up && (count === 0 || selectedIndex === 0)) {
            keyNav = false;
            selectedIndex = -1;
            svcSearchInput.focusField();
            return true;
        }
        if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
            keyNav = true;
            if (selectedIndex < 0) selectedIndex = (k === Qt.Key_Down) ? 0 : (count - 1);
            else selectedIndex = (k === Qt.Key_Down) ? (selectedIndex + 1) % count : Math.max(0, selectedIndex - 1);
            svcListView.positionViewAtIndex(selectedIndex, ListView.Contain);
            return true;
        }
        if (count > 0 && selectedIndex >= 0 && selectedIndex < count) {
            const svc = filteredServices[selectedIndex];
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
                toggleExpanded(svc);
                return true;
            }
            if (expandedUnit === svc.unit) {
                if (k === Qt.Key_S) {
                    requestAction(svc, svc.active ? "stop" : "start", false);
                    return true;
                }
                if (k === Qt.Key_R) {
                    // Restart only makes sense for a running unit.
                    if (svc.active) requestAction(svc, "restart", false);
                    return true;
                }
            }
        }
        if (k === Qt.Key_R) {
            refreshRequested();
            return true;
        }
        return false;
    }

    // Expanding the last rows must bring the whole drawer into view.
    function toggleExpanded(svc) {
        disarm();
        expandedUnit = (expandedUnit === svc.unit) ? "" : svc.unit;
        Qt.callLater(() => svcListView.positionViewAtIndex(selectedIndex, ListView.Contain));
    }

    readonly property var detail: servicesDetail || ({
        totalMemLabel: "0 MB",
        activeCount: 0,
        services: []
    })

    readonly property var allServices: detail.services || []

    readonly property var filteredServices: {
        const list = allServices;
        const q = (searchQuery || "").trim().toLowerCase();
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const s = list[i];
            if (filterMode === "active" && !s.active) continue;
            if (filterMode === "inactive" && s.active) continue;
            if (q) {
                const hay = ((s.name || "") + " " + (s.unit || "") + " " + (s.description || "")).toLowerCase();
                if (hay.indexOf(q) < 0) continue;
            }
            out.push(s);
        }
        return out;
    }

    Column {
        anchors.fill: parent
        spacing: 8

        // Hero Summary Card
        Rectangle {
            width: parent.width
            height: 58
            radius: 6
            color: theme.sectionFill
            readonly property bool uiSection: true

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: filterRow.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Row {
                    spacing: 8

                    Text {
                        text: (view.detail.activeCount || 0) + "/" + view.allServices.length
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 18
                        font.weight: Font.Bold
                    }

                    UiNotice {
                        anchors.verticalCenter: parent.verticalCenter
                        theme: view.theme
                        text: (view.detail.activeCount || 0) > 0 ? "Active" : "Off"
                        tone: (view.detail.activeCount || 0) > 0 ? "success" : "neutral"
                    }
                }

                Text {
                    width: parent.width
                    text: "Total RSS " + (view.detail.totalMemLabel || "0 MB") + " · systemd"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    elide: Text.ElideRight
                }
            }

            UiSegmented {
                id: filterRow
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                hPad: 8
                items: ["All", "On", "Off"]
                currentIndex: view.filterMode === "active" ? 1 : (view.filterMode === "inactive" ? 2 : 0)
                onItemSelected: i => {
                    view.clearKeyNav();
                    view.filterMode = i === 1 ? "active" : (i === 2 ? "inactive" : "all");
                }
            }
        }

        // Spotlight Search + Refresh
        Item {
            width: parent.width
            height: 26

            UiTextField {
                id: svcSearchInput
                anchors.left: parent.left
                anchors.right: svcRefBtn.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                dense: true
                icon: "search"
                shortcutKey: "/"
                placeholder: "Spotlight: search systemd service..."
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
                    view.keyNav = view.filteredServices.length > 0;
                    view.selectedIndex = view.filteredServices.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
                onAccepted: {
                    clearFocus();
                    view.keyNav = view.filteredServices.length > 0;
                    view.selectedIndex = view.filteredServices.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
            }

            NotchIconButton {
                id: svcRefBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                size: 26
                icon: "refresh"
                label: "Refresh"
                keys: "R"
                tone: view.loading ? "accent" : "muted"
                onClicked: view.refreshRequested()
            }
        }

        // Scrollable Expandable Services List
        Rectangle {
            width: parent.width
            height: parent.height - 58 - 26 - 16
            radius: 6
            color: theme.sectionFill
            readonly property bool uiSection: true

            ListView {
                id: svcListView
                anchors.fill: parent
                anchors.margins: 6
                model: view.filteredServices
                clip: true
                spacing: 3
                boundsBehavior: Flickable.StopAtBounds
                // Every poll replaces the model array and the list restarts at the top:
                // bring the focused row (and its open drawer) back into view.
                onModelChanged: {
                    if (view.selectedIndex >= 0) {
                        Qt.callLater(() => svcListView.positionViewAtIndex(view.selectedIndex, ListView.Contain));
                    }
                }

                delegate: Rectangle {
                    id: sRow
                    required property var modelData
                    required property int index
                    readonly property bool expanded: view.expandedUnit === modelData.unit
                    readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index

                    width: ListView.view.width
                    height: expanded ? 86 : 34
                    radius: 6
                    clip: true
                    scale: sRowMouse.pressed ? 0.98 : 1.0
                    readonly property bool uiCurrent: expanded || kbdFocused || sRowMouse.containsMouse
                    color: uiCurrent ? theme.sectionCurrent : theme.softClear

                    Behavior on height { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    // Pressed overlay (entry `interaction-states`).
                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        visible: sRowMouse.pressed
                        color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                    }

                    // 2px left focus bar (entry `interaction-states`).
                    Rectangle {
                        visible: sRow.kbdFocused
                        x: 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: Math.min(20, Math.max(12, parent.height * 0.48))
                        radius: 1
                        color: theme.accent
                    }

                    // Keep the drawer in view while the row grows (the list sees 34 px at click time).
                    onHeightChanged: {
                        if (!expanded || height <= 40) return;
                        const overflow = y + height - (svcListView.contentY + svcListView.height);
                        if (overflow > 0) svcListView.contentY += overflow;
                    }

                    // The pointer leaving the row cancels a pointer-armed stop/restart.
                    HoverHandler {
                        onHoveredChanged: {
                            if (!hovered) armAction.pointerLeft(sRow.modelData.unit);
                        }
                    }

                    MouseArea {
                        id: sRowMouse
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        height: 34
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: mouse => {
                            const p = mapToItem(view, mouse.x, mouse.y);
                            view.notePointerMove(p.x, p.y);
                        }
                        onClicked: {
                            view.keyNav = false;
                            view.selectedIndex = sRow.index;
                            view.toggleExpanded(sRow.modelData);
                        }
                    }

                    // Top summary line
                    Item {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        height: 34

                        Row {
                            anchors.left: parent.left
                            anchors.right: sRightMeta.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 6
                                height: 6
                                radius: 3
                                color: sRow.modelData.active ? theme.success : theme.fgMuted
                                opacity: sRow.modelData.active ? 1.0 : 0.45
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: sRow.modelData.name || ""
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontBody
                                font.weight: Font.DemiBold
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: scopeTxt.implicitWidth + 8
                                height: 16
                                radius: 4
                                color: sRow.expanded || sRow.kbdFocused || sRowMouse.containsMouse ? theme.softDeep : theme.controlFill(parent)

                                Text {
                                    id: scopeTxt
                                    anchors.centerIn: parent
                                    text: sRow.modelData.scope || ""
                                    color: theme.fgMuted
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontMicro
                                    font.weight: Font.Medium
                                }
                            }
                        }

                        Row {
                            id: sRightMeta
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: sRow.modelData.active ? (sRow.modelData.memLabel || "0 MB") : "off"
                                color: sRow.modelData.active ? theme.fg : theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                                font.weight: Font.DemiBold
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: sRow.modelData.uptime || ""
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                            }
                        }
                    }

                    // Expanded details + Start / Stop / Restart actions
                    Item {
                        visible: sRow.expanded
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.topMargin: 34
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        anchors.bottomMargin: 6

                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            height: 1
                            color: theme.softTrack
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.right: pidTxt.left
                            anchors.rightMargin: 8
                            y: 6
                            text: sRow.modelData.description || sRow.modelData.unit || ""
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            elide: Text.ElideRight
                        }

                        Text {
                            id: pidTxt
                            anchors.right: parent.right
                            y: 6
                            text: sRow.modelData.pid > 0 ? ("PID " + sRow.modelData.pid) : "no PID"
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                            font.weight: Font.Medium
                        }

                        Text {
                            anchors.left: parent.left
                            anchors.right: svcBtns.left
                            anchors.rightMargin: 8
                            anchors.bottom: parent.bottom
                            text: sRow.modelData.unit || ""
                            color: theme.fgMuted
                            opacity: 0.78
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                            elide: Text.ElideRight
                        }

                        Row {
                            id: svcBtns
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            spacing: 4

                            // Stop and restart take two clicks; the first arms the button.
                            NotchIconButton {
                                visible: sRow.modelData.active
                                theme: view.theme
                                size: 26
                                icon: "refresh"
                                label: armAction.isArmed(sRow.modelData.unit, "restart") ? "Confirm restart" : "Restart"
                                keys: "R"
                                tone: "accent"
                                armed: armAction.isArmed(sRow.modelData.unit, "restart")
                                onClicked: view.requestAction(sRow.modelData, "restart", true)
                            }
                            NotchIconButton {
                                visible: sRow.modelData.active
                                theme: view.theme
                                size: 26
                                icon: "stop"
                                label: armAction.isArmed(sRow.modelData.unit, "stop") ? "Confirm stop" : "Stop"
                                keys: "S"
                                tone: "danger"
                                armed: armAction.isArmed(sRow.modelData.unit, "stop")
                                onClicked: view.requestAction(sRow.modelData, "stop", true)
                            }
                            NotchIconButton {
                                visible: !sRow.modelData.active
                                theme: view.theme
                                size: 26
                                icon: "play_arrow"
                                label: "Start"
                                keys: "S"
                                tone: "success"
                                onClicked: view.requestAction(sRow.modelData, "start", true)
                            }
                        }
                    }
                }
            }

            UiScrollbar {
                theme: view.theme
                target: svcListView
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 6
                anchors.bottomMargin: 6
            }

            Text {
                anchors.centerIn: parent
                visible: view.filteredServices.length === 0
                text: view.loading ? "Loading services..." : "No matching services"
                color: theme.fgMuted
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontBody
            }
        }
    }
}
