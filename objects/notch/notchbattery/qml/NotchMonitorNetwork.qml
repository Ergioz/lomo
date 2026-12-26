// Proportional Cockpit Monitor detail view for Network & Wi-Fi:
//   - Live throughput hero card (down/up rates + session totals + flat Shapes sparkline).
//   - 2-column Bento row: Wi-Fi link (SSID, dBm, band/channel, link rate) and
//     Route & Ping (local IP copyable via wl-copy, gateway, clickable Ping pill).
//   - UiTextField search + Interfaces / Apps NotchIconButtons + scrollable list with UiScrollbar.
import QtQuick
import QtQuick.Shapes
import Quickshell
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var theme
    required property var networkDetail
    property var netHistory: [0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05]
    property bool loading: false

    signal refreshRequested()
    signal pingRequested()
    signal focusRestoreRequested()

    property string netTab: "interfaces" // "interfaces" | "apps"
    property string searchQuery: ""
    property string copiedIp: ""
    // :focus-visible rule (entry `interaction-states`): no keyboard focus bar on open.
    property int selectedIndex: -1
    property bool keyNav: false
    property point lastPointerPos: Qt.point(-1, -1)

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

    // Shortcut rows for the current state: search focus or the list.
    readonly property var hintRows: {
        if (netSearchInput.inputActiveFocus) return NotchFormat.searchHintRows("Back");
        const list = netTab === "interfaces" ? filteredIfaces : filteredConns;
        const first = [];
        if (list.length > 1) first.push({ key: "↑↓", label: "Move" });
        if (list.length > 0 && selectedIndex >= 0) first.push({ key: "↵", label: "Copy" });
        first.push({ key: "P", label: "Ping" });
        if (detail.localIp) first.push({ key: "C", label: "My IP" });
        return [first, [{ key: "1-2", label: "Section" }, { key: "⇥", label: "Switch" },
                        { key: "/", label: "Search" }, { key: "R", label: "Refresh" }, { key: "Esc", label: "Back" }]];
    }

    function handleKeyPressed(event) {
        if (netSearchInput.inputActiveFocus) return false;
        const k = event.key;
        // One-shot keys act once (P would ping per repeat); only focus movement repeats.
        if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;
        if (k === Qt.Key_R) { refreshRequested(); return true; }
        if (k === Qt.Key_P) { pingRequested(); return true; }
        if (k === Qt.Key_C && detail.localIp) { copyToClipboard(detail.localIp); return true; }
        if (k === Qt.Key_Slash) { netSearchInput.focusField(); return true; }
        if (k === Qt.Key_1) { netTab = "interfaces"; selectedIndex = -1; keyNav = false; return true; }
        if (k === Qt.Key_2) { netTab = "apps"; selectedIndex = -1; keyNav = false; return true; }
        if (k === Qt.Key_Tab) {
            netTab = (netTab === "interfaces") ? "apps" : "interfaces";
            const nextList = netTab === "interfaces" ? filteredIfaces : filteredConns;
            keyNav = nextList.length > 0;
            selectedIndex = nextList.length > 0 ? 0 : -1;
            return true;
        }
        const list = netTab === "interfaces" ? filteredIfaces : filteredConns;
        const count = list.length;
        if (k === Qt.Key_Up && (count === 0 || selectedIndex === 0)) {
            keyNav = false;
            selectedIndex = -1;
            netSearchInput.focusField();
            return true;
        }
        if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
            keyNav = true;
            if (selectedIndex < 0) selectedIndex = (k === Qt.Key_Down) ? 0 : (count - 1);
            else selectedIndex = (k === Qt.Key_Down) ? (selectedIndex + 1) % count : Math.max(0, selectedIndex - 1);
            netListView.positionViewAtIndex(selectedIndex, ListView.Contain);
            return true;
        }
        if (count > 0 && selectedIndex >= 0 && selectedIndex < count && (k === Qt.Key_Return || k === Qt.Key_Enter)) {
            const it = list[selectedIndex];
            if (netTab === "interfaces" && it.ip) copyToClipboard(it.ip);
            else if (it.remote) copyToClipboard(it.remote);
            return true;
        }
        return false;
    }

    readonly property var detail: networkDetail || ({
        iface: "", downLabel: "0 B/s", upLabel: "0 B/s",
        rxTotalLabel: "0 B", txTotalLabel: "0 B",
        ssid: "", dbm: null, signalPct: null, band: "", channel: "", linkRate: "",
        localIp: "", gateway: "", pingMs: null,
        interfaces: [], connections: []
    })

    readonly property var filteredIfaces: {
        const list = detail.interfaces || [];
        const q = (searchQuery || "").trim().toLowerCase();
        if (!q) return list;
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const it = list[i];
            if ((it.name || "").toLowerCase().indexOf(q) >= 0
                || (it.ip || "").toLowerCase().indexOf(q) >= 0
                || (it.kind || "").toLowerCase().indexOf(q) >= 0) {
                out.push(it);
            }
        }
        return out;
    }

    readonly property var filteredConns: {
        const list = detail.connections || [];
        const q = (searchQuery || "").trim().toLowerCase();
        if (!q) return list;
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const it = list[i];
            if ((it.app || "").toLowerCase().indexOf(q) >= 0
                || (it.remote || "").toLowerCase().indexOf(q) >= 0
                || (it.proto || "").toLowerCase().indexOf(q) >= 0) {
                out.push(it);
            }
        }
        return out;
    }

    function copyToClipboard(text) {
        if (!text) return;
        if (!RuntimeMode.preview) Quickshell.execDetached(["wl-copy", text]);
        copiedIp = text;
        copiedResetTimer.restart();
    }

    Timer {
        id: copiedResetTimer
        interval: 1500
        onTriggered: view.copiedIp = ""
    }

    Column {
        anchors.fill: parent
        spacing: 8

        // Live Throughput Hero Card
        Rectangle {
            width: parent.width
            height: 58
            radius: 6
            color: theme.sectionFill
            readonly property bool uiSection: true

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: netSpark.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Row {
                    spacing: 8

                    Text {
                        text: "↓ " + (view.detail.downLabel || "0 B/s")
                        color: theme.accent
                        font.family: theme.uiFontFamily
                        font.pixelSize: 16
                        font.weight: Font.Bold
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "↑ " + (view.detail.upLabel || "0 B/s")
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }
                }

                Text {
                    width: parent.width
                    text: "Session ↓ " + (view.detail.rxTotalLabel || "0 B")
                        + " · ↑ " + (view.detail.txTotalLabel || "0 B")
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    elide: Text.ElideRight
                }
            }

            // Live Flat-Fill Sparkline matching UiCharts & NotchMonitorProcesses (no gradient)
            Item {
                id: netSpark
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 84
                height: 36
                readonly property var samples: view.netHistory
                readonly property var pts: {
                    const vals = samples || [];
                    const n = vals.length;
                    if (n < 2) return [];
                    const padY = 3;
                    const usableH = Math.max(4, height - padY * 2);
                    const step = width / (n - 1);
                    const out = [];
                    for (let i = 0; i < n; i++) {
                        const v = Math.min(1, Math.max(0.05, Number(vals[i] || 0)));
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
                            path: netSpark.pts.length > 1 ? netSpark.pts.concat([
                                Qt.point(netSpark.width, netSpark.height),
                                Qt.point(0, netSpark.height)
                            ]) : []
                        }
                    }

                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: theme.accent
                        strokeWidth: 2
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        PathPolyline { path: netSpark.pts }
                    }
                }
            }
        }

        // Wi-Fi Link Quality + Route & Ping Bento 2-Col
        Row {
            width: parent.width
            spacing: 6

            // Left: Wi-Fi Link Card
            Rectangle {
                width: Math.floor((parent.width - 6) * 0.54)
                height: 62
                radius: 6
                color: theme.sectionFill
                readonly property bool uiSection: true

                Item {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8

                    Text {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        text: "Wi-Fi link"
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0
                    }

                    UiNotice {
                        visible: view.detail.dbm !== null && view.detail.dbm !== undefined
                        anchors.right: parent.right
                        anchors.top: parent.top
                        theme: view.theme
                        text: visible ? (view.detail.dbm + " dBm") : ""
                        tone: "success"
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        y: 16
                        text: view.detail.ssid
                            ? (view.detail.ssid + (view.detail.signalPct !== null && view.detail.signalPct !== undefined ? " · " + view.detail.signalPct + "%" : ""))
                            : (view.detail.iface || "No link")
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        text: {
                            const parts = [];
                            if (view.detail.band) parts.push(view.detail.band);
                            if (view.detail.channel) parts.push(view.detail.channel);
                            if (view.detail.linkRate) parts.push(view.detail.linkRate);
                            return parts.length > 0 ? parts.join(" · ") : "Wired / Idle";
                        }
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontMicro
                        elide: Text.ElideRight
                    }
                }
            }

            // Right: Route & Ping Card
            Rectangle {
                width: parent.width - Math.floor((parent.width - 6) * 0.54) - 6
                height: 62
                radius: 6
                scale: ipMouse.pressed ? 0.98 : 1.0
                color: ipMouse.containsMouse ? theme.sectionActive : theme.sectionFill
                readonly property bool uiSection: true
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                Rectangle {
                    anchors.fill: parent
                    radius: 12
                    visible: ipMouse.pressed
                    color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                }

                Item {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    anchors.topMargin: 8
                    anchors.bottomMargin: 8

                    Text {
                        anchors.left: parent.left
                        anchors.top: parent.top
                        text: "Route"
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        width: pingTxt.implicitWidth + 12
                        height: 16
                        radius: 4
                        scale: pingMouse.pressed ? 0.98 : 1.0
                        color: pingMouse.containsMouse ? theme.softAccentFill : theme.softAccent
                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                        Rectangle {
                            anchors.fill: parent
                            radius: 4
                            visible: pingMouse.pressed
                            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                        }

                        Text {
                            id: pingTxt
                            anchors.centerIn: parent
                            text: view.detail.pingMs !== null && view.detail.pingMs !== undefined
                                ? (view.detail.pingMs + " ms") : "Ping"
                            color: theme.accent
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                            font.weight: Font.Bold
                        }

                        MouseArea {
                            id: pingMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: view.pingRequested()
                        }
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        y: 16
                        text: view.copiedIp !== "" && view.copiedIp === view.detail.localIp
                            ? "Copied IP!"
                            : (view.detail.localIp || "—")
                        color: view.copiedIp === view.detail.localIp && view.copiedIp !== ""
                            ? theme.accent : theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: Font.Bold
                        elide: Text.ElideRight
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        text: view.detail.gateway ? ("GW " + view.detail.gateway) : "No gateway"
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontMicro
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: ipMouse
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 36
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: view.copyToClipboard(view.detail.localIp)
                }
            }
        }

        // Spotlight + Ifaces / Apps toggle
        Item {
            width: parent.width
            height: 26

            UiTextField {
                id: netSearchInput
                anchors.left: parent.left
                anchors.right: netCtrls.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                dense: true
                icon: "search"
                shortcutKey: "/"
                placeholder: "Spotlight: interface or app..."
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
                    const list = view.netTab === "interfaces" ? view.filteredIfaces : view.filteredConns;
                    view.keyNav = list.length > 0;
                    view.selectedIndex = list.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
                onAccepted: {
                    clearFocus();
                    const list = view.netTab === "interfaces" ? view.filteredIfaces : view.filteredConns;
                    view.keyNav = list.length > 0;
                    view.selectedIndex = list.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
            }

            Row {
                id: netCtrls
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "lan"
                    label: "Interfaces"
                    keys: "1"
                    toggled: view.netTab === "interfaces"
                    onClicked: {
                        view.clearKeyNav();
                        view.netTab = "interfaces";
                    }
                }
                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "apps"
                    label: "Active apps"
                    keys: "2"
                    toggled: view.netTab === "apps"
                    onClicked: {
                        view.clearKeyNav();
                        view.netTab = "apps";
                    }
                }
            }
        }

        // Scrollable Interfaces / Active Apps List
        Rectangle {
            width: parent.width
            height: parent.height - 58 - 62 - 26 - 24
            radius: 6
            color: theme.sectionFill
            readonly property bool uiSection: true

            ListView {
                id: netListView
                anchors.fill: parent
                anchors.margins: 6
                model: view.netTab === "interfaces" ? view.filteredIfaces : view.filteredConns
                clip: true
                spacing: 3
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: nRow
                    required property var modelData
                    required property int index
                    readonly property bool isIface: view.netTab === "interfaces"
                    readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index
                    readonly property bool canCopy: isIface ? !!modelData.ip : !!modelData.remote
                    width: ListView.view.width
                    height: 30
                    radius: 6
                    scale: (canCopy && nRowMouse.pressed) ? 0.98 : 1.0
                    readonly property bool uiCurrent: kbdFocused || nRowMouse.containsMouse
                    color: uiCurrent ? theme.sectionCurrent : theme.softClear
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        visible: nRow.canCopy && nRowMouse.pressed
                        color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                    }

                    // 2px left focus bar (entry `interaction-states`).
                    Rectangle {
                        visible: nRow.kbdFocused
                        x: 0
                        anchors.verticalCenter: parent.verticalCenter
                        width: 2
                        height: Math.min(20, Math.max(12, parent.height * 0.48))
                        radius: 1
                        color: theme.accent
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.right: nMeta.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Rectangle {
                            visible: nRow.isIface
                            anchors.verticalCenter: parent.verticalCenter
                            width: 6
                            height: 6
                            radius: 3
                            color: nRow.modelData.up ? theme.success : theme.fgMuted
                            opacity: nRow.modelData.up ? 1.0 : 0.45
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: nRow.isIface ? (nRow.modelData.name || "") : (nRow.modelData.app || "")
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: badgeTxt.implicitWidth + 8
                            height: 16
                            radius: 4
                            color: nRow.kbdFocused || nRowMouse.containsMouse ? theme.softDeep : theme.controlFill(parent)

                            Text {
                                id: badgeTxt
                                anchors.centerIn: parent
                                text: nRow.isIface
                                    ? (nRow.modelData.kind || "")
                                    : ((nRow.modelData.proto || "") + " · " + (nRow.modelData.count || 1))
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontMicro
                                font.weight: Font.Medium
                            }
                        }
                    }

                    Text {
                        id: nMeta
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: nRow.isIface
                            ? (nRow.modelData.ip || nRow.modelData.speed || "")
                            : (nRow.modelData.remote || "")
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        font.weight: Font.Medium
                        elide: Text.ElideMiddle
                        width: Math.min(implicitWidth, 130)
                        horizontalAlignment: Text.AlignRight
                    }

                    MouseArea {
                        id: nRowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: nRow.canCopy ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onPositionChanged: mouse => {
                            const p = mapToItem(view, mouse.x, mouse.y);
                            view.notePointerMove(p.x, p.y);
                        }
                        onClicked: {
                            view.clearKeyNav();
                            if (nRow.isIface && nRow.modelData.ip) {
                                view.copyToClipboard(nRow.modelData.ip);
                            } else if (!nRow.isIface && nRow.modelData.remote) {
                                view.copyToClipboard(nRow.modelData.remote);
                            }
                        }
                    }
                }
            }

            UiScrollbar {
                theme: view.theme
                target: netListView
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 6
                anchors.bottomMargin: 6
            }

            Text {
                anchors.centerIn: parent
                visible: (view.netTab === "interfaces" ? view.filteredIfaces.length : view.filteredConns.length) === 0
                text: view.loading ? "Collecting network telemetry..." : "No matching entries"
                color: theme.fgMuted
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontBody
            }
        }
    }
}
