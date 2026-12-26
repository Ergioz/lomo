// Rich Wi-Fi Control Center sub-view for the notch:
//   - Power toggle, Scan, Hidden network onboarding, and `nmtui` fallback.
//   - Personal (Open / WPA-PSK / SAE) quick connect with inline PSK entry.
//   - WPA2/WPA3-Enterprise (802.1X / EAP) onboarding form (PEAP/TTLS/PWD,
//     Phase 2 auth, identity, password, anonymous identity, domain suffix).
//   - Per-network Advanced Settings inspector (Forget, Auto-connect, Metered,
//     MAC privacy mode, custom DNS, IPv4/gateway telemetry).
import QtQuick
import Quickshell
import Quickshell.Networking
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var theme
    property var wifiDevice: null
    property var sortedNetworks: []
    property var wifiProfile: null
    property bool wifiBusy: false
    property string statusMessage: ""
    property bool statusError: false

    signal requestProfile(string ssid)
    signal requestProfileSet(string id, string field, string value)
    signal requestForget(string id)
    signal requestEnterpriseConnect(var payload)
    signal requestHiddenConnect(string ssid, string password)
    signal focusRestoreRequested()

    // "list" | "enterprise" | "hidden" | "detail"
    property string viewMode: "list"
    // :focus-visible rule (entry `interaction-states`): no keyboard focus bar on open.
    property int selectedIndex: -1
    property bool keyNav: false
    property point lastPointerPos: Qt.point(-1, -1)
    property var pendingPskNetwork: null

    function clearKeyNav() {
        if (keyNav || selectedIndex >= 0) {
            keyNav = false;
            selectedIndex = -1;
            selectedName = "";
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
    property var detailNetwork: null
    property string detailSsid: ""
    property string eapSsid: ""
    property bool eapHidden: false
    property string eapMethod: "peap"
    property string eapPhase2: "mschapv2"
    property bool showEapPassword: false
    // Focus follows the network, not the row number: the list re-sorts as signals change.
    property string selectedName: ""
    // Forget deletes the saved password: first press arms, second confirms.
    NotchArm { id: forgetArm }
    readonly property bool forgetArmed: forgetArm.armed

    readonly property var selectedNetwork: (selectedIndex >= 0 && selectedIndex < sortedNetworks.length)
        ? sortedNetworks[selectedIndex] : null

    // Dynamic body height so empty/short lists and sub-forms hug their content.
    readonly property real preferredBodyHeight: {
        if (viewMode === "hidden") return 26 + 8 + 170;
        // The page: title, summary, rows card (three rows and the DNS block), buttons.
        if (viewMode === "detail") return 26 + 8 + 50 + 8 + (3 * 30 + 52 + 8) + 8 + 30;
        if (viewMode === "enterprise") return 300;
        const extra = (statusMessage !== "" ? 34 : 0) + (pendingPskNetwork !== null ? 44 : 0);
        const listH = sortedNetworks.length === 0
            ? 64
            : Math.min(266, sortedNetworks.length * 34 + 12);
        return Math.min(300, 26 + 8 + extra + listH);
    }

    onSortedNetworksChanged: {
        if (selectedName === "") return;
        const i = NotchFormat.indexByKey(sortedNetworks, "name", selectedName);
        if (i >= 0) {
            if (selectedIndex !== i) selectedIndex = i;
            return;
        }
        selectedName = "";
        selectedIndex = Math.min(selectedIndex, Math.max(0, sortedNetworks.length - 1));
    }

    function selectIndex(i) {
        selectedIndex = i;
        selectedName = (i >= 0 && i < sortedNetworks.length) ? sortedNetworks[i].name : "";
    }

    // Shortcut rows for the current mode and focus: only keys that act now.
    readonly property var hintRows: {
        const wifiOn = wifiDevice !== null && Networking.wifiEnabled;
        if (viewMode === "list" && pendingPskNetwork !== null) {
            return [[{ key: "↵", label: "Connect" }, { key: "Esc", label: "Cancel" }]];
        }
        if (viewMode === "detail") {
            const net = detailNetwork;
            return [[{ key: "↑↓", label: "Move" }, { key: "␣/↵", label: "Toggle" }], [
                { key: "C", label: (net && net.connected) ? "Disconnect" : "Connect" },
                { key: "F", label: forgetArmed ? "Confirm forget" : "Forget" },
                { key: "Esc", label: forgetArmed ? "Cancel" : "Back" }
            ]];
        }
        if (viewMode !== "list") {
            return [[{ key: "⇥", label: "Next field" }, { key: "↵", label: viewMode === "hidden" ? "Next / Connect" : "Connect" },
                     { key: "Esc", label: "Cancel" }]];
        }
        const rows = [];
        const net = selectedNetwork;
        if (net) {
            rows.push([{ key: "↑↓", label: "Move" },
                       { key: "␣", label: net.connected ? "Disconnect" : "Connect" },
                       { key: "↵", label: (net.known || net.connected) ? "Details" : "Password" }]);
        }
        const second = [{ key: "P", label: wifiOn ? "Power off" : "Power on" }];
        if (wifiOn) second.push({ key: "H", label: "Hidden" }, { key: "R", label: "Scan" });
        second.push({ key: "T", label: "nmtui" }, { key: "Esc", label: "Back" });
        rows.push(second);
        return rows;
    }

    function resetState() {
        viewMode = "list";
        selectedIndex = 0;
        selectedName = "";
        forgetArm.disarm();
        pendingPskNetwork = null;
        detailNetwork = null;
        detailSsid = "";
        statusMessage = "";
        statusError = false;
    }

    function hasTextInputFocus() {
        return pskInput.inputActiveFocus || eapIdentityInput.inputActiveFocus
            || eapPasswordInput.inputActiveFocus || eapAnonInput.inputActiveFocus
            || eapDomainInput.inputActiveFocus || hiddenSsidInput.inputActiveFocus
            || hiddenPassInput.inputActiveFocus || dnsInput.inputActiveFocus;
    }

    function handleKeyPressed(event) {
        if (hasTextInputFocus()) return false;
        const k = event.key;
        // One-shot keys act once; only focus movement repeats.
        if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;
        if (k !== Qt.Key_F) forgetArm.disarm();
        if (viewMode === "list") {
            if (k === Qt.Key_R && wifiDevice && Networking.wifiEnabled) {
                wifiDevice.scannerEnabled = !wifiDevice.scannerEnabled;
                return true;
            }
            if (k === Qt.Key_P && wifiDevice) {
                RuntimeMode.toggleWifi();
                return true;
            }
            if (k === Qt.Key_H && wifiDevice && Networking.wifiEnabled) {
                pendingPskNetwork = null;
                hiddenSsidInput.text = "";
                hiddenPassInput.text = "";
                statusMessage = "";
                viewMode = "hidden";
                hiddenSsidInput.focusField();
                return true;
            }
            if (k === Qt.Key_T) {
                if (!RuntimeMode.preview) Quickshell.execDetached(["ghostty", "-e", "nmtui"]);
                return true;
            }
            const count = sortedNetworks.length;
            if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
                keyNav = true;
                if (selectedIndex < 0) selectIndex(k === Qt.Key_Down ? 0 : (count - 1));
                else selectIndex(k === Qt.Key_Down ? (selectedIndex + 1) % count : (selectedIndex - 1 + count) % count);
                wifiListView.positionViewAtIndex(selectedIndex, ListView.Contain);
                return true;
            }
            if (count > 0 && selectedIndex >= 0 && selectedIndex < count) {
                const net = sortedNetworks[selectedIndex];
                if (k === Qt.Key_Space) {
                    if (net.connected) net.disconnect();
                    else if (net.known || net.security === WifiSecurityType.Open) net.connect();
                    else if (isEnterpriseSecurity(net.security)) openEnterpriseFor(net.name, false);
                    else {
                        pendingPskNetwork = net;
                        pskInput.text = "";
                        pskInput.focusField();
                    }
                    return true;
                }
                if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_S) {
                    if (net.known || net.connected) openDetailFor(net);
                    else if (net.security === WifiSecurityType.Open) net.connect();
                    else if (isEnterpriseSecurity(net.security)) openEnterpriseFor(net.name, false);
                    else {
                        pendingPskNetwork = net;
                        pskInput.text = "";
                        pskInput.focusField();
                    }
                    return true;
                }
            }
            return false;
        }
        if (viewMode === "detail") {
            // Auto-connect is the page's one switch row the keys reach.
            if (k === Qt.Key_Down || k === Qt.Key_Up) { detailFocused = true; return true; }
            if ((k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) && detailFocused) {
                toggleAutoconnect();
                return true;
            }
            if (k === Qt.Key_C && detailNetwork) {
                if (detailNetwork.connected) detailNetwork.disconnect();
                else detailNetwork.connect();
                return true;
            }
            if (k === Qt.Key_F) {
                if (forgetArm.press(detailSsid, "forget", false)) forgetNetwork();
                return true;
            }
        }
        return false;
    }

    function forgetNetwork() {
        forgetArm.disarm();
        if (detailNetwork) detailNetwork.forget();
        requestForget((wifiProfile && wifiProfile.uuid) || detailSsid);
        viewMode = "list";
        focusRestoreRequested();
    }

    function submitHidden() {
        if (wifiBusy || hiddenSsidInput.text.trim() === "") return;
        statusMessage = "";
        requestHiddenConnect(hiddenSsidInput.text.trim(), hiddenPassInput.text);
    }

    function submitEnterprise() {
        if (wifiBusy || eapIdentityInput.text.trim() === "" || eapPasswordInput.text === "") return;
        statusMessage = "";
        requestEnterpriseConnect({
            ssid: eapSsid,
            identity: eapIdentityInput.text.trim(),
            password: eapPasswordInput.text,
            eap: eapMethod,
            phase2: eapPhase2,
            anonymousIdentity: eapAnonInput.text.trim(),
            domainSuffix: eapDomainInput.text.trim(),
            hidden: eapHidden
        });
    }

    function handleEscape() {
        if (forgetArm.armed) {
            forgetArm.disarm();
            return true;
        }
        if (pendingPskNetwork !== null) {
            pendingPskNetwork = null;
            focusRestoreRequested();
            return true;
        }
        if (viewMode !== "list") {
            viewMode = "list";
            focusRestoreRequested();
            return true;
        }
        return false;
    }

    function isEnterpriseSecurity(sec) {
        return sec === WifiSecurityType.Wpa2Eap
            || sec === WifiSecurityType.WpaEap
            || sec === WifiSecurityType.Wpa3SuiteB192;
    }

    function securityLabel(sec) {
        if (sec === WifiSecurityType.Open) return "Open";
        if (isEnterpriseSecurity(sec)) return "EAP";
        if (sec === WifiSecurityType.Sae) return "WPA3";
        if (sec === WifiSecurityType.Owe) return "OWE";
        return "WPA";
    }

    // The Auto-connect row has the keys.
    property bool detailFocused: false
    function toggleAutoconnect() {
        if (!wifiProfile || !wifiProfile.found) return;
        requestProfileSet(wifiProfile.uuid || detailSsid, "autoconnect", wifiProfile.autoconnect ? "no" : "yes");
    }

    function openDetailFor(net) {
        detailFocused = false;
        pendingPskNetwork = null;
        detailNetwork = net;
        detailSsid = net ? net.name : "";
        statusMessage = "";
        viewMode = "detail";
        if (detailSsid) requestProfile(detailSsid);
    }

    function openEnterpriseFor(ssid, hidden) {
        pendingPskNetwork = null;
        eapSsid = ssid || "";
        eapHidden = !!hidden;
        eapMethod = "peap";
        eapPhase2 = "mschapv2";
        showEapPassword = false;
        eapIdentityInput.text = "";
        eapPasswordInput.text = "";
        eapAnonInput.text = "";
        eapDomainInput.text = "";
        statusMessage = "";
        viewMode = "enterprise";
        eapIdentityInput.focusField();
    }

    function onActionResult(reply) {
        statusMessage = reply.message || (reply.ok ? "Done" : "Action failed");
        statusError = !reply.ok;
        if (reply.ok && viewMode !== "list") {
            viewMode = "list";
            focusRestoreRequested();
        }
    }

    onWifiProfileChanged: {
        if (wifiProfile && wifiProfile.found && viewMode === "detail") {
            dnsInput.text = wifiProfile.ipv4Dns || "";
        }
    }

    // =========================================================================
    // MODE 1: NETWORK LIST
    // =========================================================================
    Column {
        anchors.fill: parent
        visible: view.viewMode === "list"
        spacing: 8

        // Top action bar (icon actions): Power (P) + Hidden (H) on the left,
        // Scan (R) + nmtui (T) on the right.
        Item {
            width: parent.width
            height: 26

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "wifi"
                    label: Networking.wifiEnabled ? "Turn Wi-Fi off" : "Turn Wi-Fi on"
                    keys: "P"
                    tone: "accent"
                    toggled: Networking.wifiEnabled
                    available: view.wifiDevice !== null
                    onClicked: RuntimeMode.toggleWifi()
                }

                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "plus"
                    label: "Hidden network"
                    keys: "H"
                    available: view.wifiDevice !== null && Networking.wifiEnabled
                    onClicked: {
                        view.pendingPskNetwork = null;
                        hiddenSsidInput.text = "";
                        hiddenPassInput.text = "";
                        view.statusMessage = "";
                        view.viewMode = "hidden";
                        hiddenSsidInput.focusField();
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "refresh"
                    label: (view.wifiDevice && view.wifiDevice.scannerEnabled) ? "Stop scan" : "Scan networks"
                    keys: "R"
                    tone: "accent"
                    toggled: view.wifiDevice !== null && view.wifiDevice.scannerEnabled
                    available: view.wifiDevice !== null && Networking.wifiEnabled
                    onClicked: {
                        if (view.wifiDevice) {
                            view.wifiDevice.scannerEnabled = !view.wifiDevice.scannerEnabled;
                        }
                    }
                }

                NotchIconButton {
                    theme: view.theme
                    size: 26
                    icon: "terminal"
                    label: "Open nmtui"
                    keys: "T"
                    onClicked: Quickshell.execDetached(["ghostty", "-e", "nmtui"])
                }
            }
        }

        // Optional feedback banner
        Rectangle {
            visible: view.statusMessage !== ""
            width: parent.width
            height: 26
            radius: 6
            color: view.statusError ? theme.softDanger : theme.softSuccess

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.right: dismissBannerBtn.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                text: view.statusMessage
                color: view.statusError ? theme.danger : theme.success
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
                font.weight: Font.Medium
                elide: Text.ElideRight
            }

            Item {
                id: dismissBannerBtn
                anchors.right: parent.right
                anchors.rightMargin: 3
                anchors.verticalCenter: parent.verticalCenter
                width: 24
                height: 24

                UiIcon {
                    anchors.centerIn: parent
                    theme: view.theme
                    name: "close"
                    color: view.statusError ? theme.danger : theme.success
                    size: 16
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: view.statusMessage = ""
                }
            }
        }

        // Inline PSK entry row when connecting to a personal protected network
        Rectangle {
            visible: view.pendingPskNetwork !== null
            width: parent.width
            height: 30
            radius: 6
            color: theme.softAccent

            Row {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 8

                Text {
                    id: pskNetName
                    anchors.verticalCenter: parent.verticalCenter
                    text: view.pendingPskNetwork ? view.pendingPskNetwork.name : ""
                    color: theme.accent
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, 92)
                }

                UiTextField {
                    id: pskInput
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - pskNetName.width - pskEapBtn.width - 16
                    theme: view.theme
                    dense: true
                    echoPassword: true
                    placeholder: "Password + Enter"
                    onEscaped: {
                        clearFocus();
                        text = "";
                        view.pendingPskNetwork = null;
                        view.focusRestoreRequested();
                    }
                    onAccepted: {
                        if (view.pendingPskNetwork && text.length > 0) {
                            view.pendingPskNetwork.connectWithPsk(text);
                            text = "";
                            view.pendingPskNetwork = null;
                            view.focusRestoreRequested();
                        }
                    }
                }

                NotchPill {

                    theme: view.theme
                    id: pskEapBtn
                    anchors.verticalCenter: parent.verticalCenter
                    label: "EAP"
                    onClicked: {
                        const nm = view.pendingPskNetwork ? view.pendingPskNetwork.name : "";
                        view.openEnterpriseFor(nm, false);
                    }
                }
            }
        }

        // Scrollable network list
        Rectangle {
            width: parent.width
            height: parent.height - 26 - 8
                - (view.statusMessage !== "" ? 34 : 0)
                - (view.pendingPskNetwork !== null ? 44 : 0)
            radius: 12
            color: theme.cardFill

            ListView {
                id: wifiListView
                anchors.fill: parent
                anchors.margins: 6
                model: view.sortedNetworks
                clip: true
                spacing: 4
                boundsBehavior: Flickable.StopAtBounds

                delegate: UiListRow {
                    id: wifiRow
                    required property var modelData
                    required property int index
                    property bool hovered: false
                    readonly property bool isEap: view.isEnterpriseSecurity(modelData.security)
                    // A new network has no details yet: the chevron asks for its password.
                    readonly property bool detailed: modelData.known || modelData.connected
                    width: ListView.view.width
                    theme: view.theme
                    icon: modelData.security !== WifiSecurityType.Open ? "lock" : "wifi"
                    title: modelData.name
                    active: modelData.connected
                    drillable: true
                    drillLabel: detailed ? "Details" : "Password"
                    current: hovered
                    keyboardFocused: view.keyNav && view.selectedIndex === index
                    onPointerMoved: hovered = true
                    onPointerLeft: hovered = false

                    function askPassword() {
                        if (isEap) view.openEnterpriseFor(modelData.name, false);
                        else {
                            view.pendingPskNetwork = modelData;
                            pskInput.text = "";
                            pskInput.focusField();
                        }
                    }
                    onClicked: {
                        view.selectIndex(index);
                        // A click on the connected network opens its details;
                        // disconnecting is an explicit action there (or Space).
                        if (modelData.connected) view.openDetailFor(modelData);
                        else if (modelData.known || modelData.security === WifiSecurityType.Open) modelData.connect();
                        else askPassword();
                    }
                    onDrilldown: {
                        view.selectIndex(index);
                        if (detailed) view.openDetailFor(modelData);
                        else askPassword();
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: {
                            const sig = Math.round(wifiRow.modelData.signalStrength * 100) + "%";
                            if (wifiRow.modelData.connected) return "Connected · " + sig;
                            if (wifiRow.modelData.stateChanging) return "...";
                            if (wifiRow.modelData.known) return "Saved · " + sig;
                            return view.securityLabel(wifiRow.modelData.security) + " · " + sig;
                        }
                        color: view.theme.fgMuted
                        font.family: view.theme.uiFontFamily
                        font.pixelSize: 10
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: view.sortedNetworks.length === 0
                    text: Networking.wifiEnabled ? "No networks found" : "Wi-Fi is turned off"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                }
            }

            UiScrollbar {
                theme: view.theme
                target: wifiListView
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 6
                anchors.bottomMargin: 6
            }
        }
    }

    // =========================================================================
    // MODE 2: ENTERPRISE (WPA2/WPA3-EAP 802.1X) FORM
    // =========================================================================
    Column {
        anchors.fill: parent
        visible: view.viewMode === "enterprise"
        spacing: 8

        Item {
            width: parent.width
            height: 26

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Enterprise 802.1X · " + (view.eapSsid || "New")
                color: theme.accent
                font.family: theme.uiFontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0
                elide: Text.ElideRight
                width: parent.width
            }
        }

        Rectangle {
            width: parent.width
            height: parent.height - 34
            radius: 12
            color: theme.cardFill

            Flickable {
                anchors.fill: parent
                anchors.margins: 12
                contentHeight: eapFormCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: eapFormCol
                    width: parent.width
                    spacing: 6

                    // EAP & Phase 2 selectors
                    Row {
                        width: parent.width
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "EAP"
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            font.weight: Font.Bold
                            width: 30
                        }

                        Repeater {
                            model: [
                                { id: "peap", label: "PEAP" },
                                { id: "ttls", label: "TTLS" },
                                { id: "pwd",  label: "PWD" }
                            ]
                            delegate: NotchPill {
                                theme: view.theme
                                required property var modelData
                                label: modelData.label
                                active: view.eapMethod === modelData.id
                                onClicked: view.eapMethod = modelData.id
                            }
                        }
                    }

                    Row {
                        visible: view.eapMethod !== "pwd"
                        width: parent.width
                        spacing: 6

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Auth"
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            font.weight: Font.Bold
                            width: 30
                        }

                        Repeater {
                            model: [
                                { id: "mschapv2", label: "MSCHAPv2" },
                                { id: "pap",      label: "PAP" },
                                { id: "gtc",      label: "GTC" }
                            ]
                            delegate: NotchPill {
                                theme: view.theme
                                required property var modelData
                                label: modelData.label
                                active: view.eapPhase2 === modelData.id
                                onClicked: view.eapPhase2 = modelData.id
                            }
                        }
                    }

                    // Identity / Username
                    UiTextField {
                        id: eapIdentityInput
                        width: parent.width
                        theme: view.theme
                        dense: true
                        placeholder: "Username / Identity (e.g. user@company.com)"
                        nextFocusItem: eapPasswordInput
                        onAccepted: eapPasswordInput.focusField()
                        onEscaped: {
                            clearFocus();
                            view.focusRestoreRequested();
                        }
                    }

                    // Password
                    Item {
                        width: parent.width
                        height: 26

                        UiTextField {
                            id: eapPasswordInput
                            anchors.fill: parent
                            theme: view.theme
                            dense: true
                            echoPassword: !view.showEapPassword
                            trailingInset: 36
                            placeholder: "Password"
                            nextFocusItem: eapAnonInput
                            onAccepted: view.submitEnterprise()
                            onEscaped: {
                                clearFocus();
                                view.focusRestoreRequested();
                            }
                        }

                        Text {
                            id: showPwToggle
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: view.showEapPassword ? "Hide" : "Show"
                            color: theme.accent
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                            font.weight: Font.Bold

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: view.showEapPassword = !view.showEapPassword
                            }
                        }
                    }

                    // Optional Anonymous Identity
                    UiTextField {
                        id: eapAnonInput
                        width: parent.width
                        theme: view.theme
                        dense: true
                        fontSize: NotchMetrics.fontCaption
                        placeholder: "Anonymous identity (optional)"
                        nextFocusItem: eapDomainInput
                        onEscaped: {
                            clearFocus();
                            view.focusRestoreRequested();
                        }
                    }

                    // Optional Domain Suffix Match
                    UiTextField {
                        id: eapDomainInput
                        width: parent.width
                        theme: view.theme
                        dense: true
                        fontSize: NotchMetrics.fontCaption
                        placeholder: "Domain suffix match (optional, e.g. radius.corp)"
                        onEscaped: {
                            clearFocus();
                            view.focusRestoreRequested();
                        }
                    }

                    // Error text inside form
                    Text {
                        visible: view.statusMessage !== "" && view.statusError
                        width: parent.width
                        text: view.statusMessage
                        color: theme.danger
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        wrapMode: Text.WordWrap
                    }

                    // Connect button
                    UiButton {
                        width: parent.width
                        theme: view.theme
                        dense: false
                        main: true
                        busy: view.wifiBusy
                        busyText: "Connecting..."
                        enabled: eapIdentityInput.text.trim() !== "" && eapPasswordInput.text !== ""
                        text: "Connect Enterprise"
                        onClicked: view.submitEnterprise()
                    }
                }
            }
        }
    }

    // =========================================================================
    // MODE 3: HIDDEN NETWORK FORM
    // =========================================================================
    Column {
        anchors.fill: parent
        visible: view.viewMode === "hidden"
        spacing: 8

        Item {
            width: parent.width
            height: 26

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Connect to hidden network"
                color: theme.accent
                font.family: theme.uiFontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0
                width: parent.width
            }
        }

        Rectangle {
            width: parent.width
            height: 170
            radius: 12
            color: theme.cardFill

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                UiTextField {
                    id: hiddenSsidInput
                    width: parent.width
                    theme: view.theme
                    dense: true
                    placeholder: "Network SSID"
                    nextFocusItem: hiddenPassInput
                    onAccepted: hiddenPassInput.focusField()
                    onEscaped: {
                        clearFocus();
                        view.focusRestoreRequested();
                    }
                }

                UiTextField {
                    id: hiddenPassInput
                    width: parent.width
                    theme: view.theme
                    dense: true
                    echoPassword: true
                    placeholder: "Password (leave empty for Open)"
                    onAccepted: view.submitHidden()
                    onEscaped: {
                        clearFocus();
                        view.focusRestoreRequested();
                    }
                }

                Row {
                    width: parent.width
                    spacing: 8

                    UiButton {
                        width: (parent.width - 8) * 0.58
                        theme: view.theme
                        dense: false
                        main: true
                        busy: view.wifiBusy
                        busyText: "Connecting..."
                        enabled: hiddenSsidInput.text.trim() !== ""
                        text: "Connect"
                        onClicked: view.submitHidden()
                    }

                    UiButton {
                        width: (parent.width - 8) * 0.42
                        theme: view.theme
                        dense: false
                        enabled: hiddenSsidInput.text.trim() !== ""
                        text: "Enterprise (802.1X)"
                        onClicked: view.openEnterpriseFor(hiddenSsidInput.text.trim(), true)
                    }
                }

                Text {
                    visible: view.statusMessage !== "" && view.statusError
                    width: parent.width
                    text: view.statusMessage
                    color: theme.danger
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    elide: Text.ElideRight
                }
            }
        }
    }

    // =========================================================================
    // MODE 4: PER-NETWORK ADVANCED SETTINGS INSPECTOR
    // =========================================================================
    UiDetailPage {
        visible: view.viewMode === "detail"
        width: parent.width
        theme: view.theme
        title: (view.detailSsid || "Network") + " · Details"
        summaryTag: {
            const prof = view.wifiProfile;
            if (!prof || !prof.found) return "LOADING...";
            const sec = (prof.security || "open").toUpperCase(); // audit-ok: WPA acronyms
            return prof.eapIdentity ? sec + " · " + prof.eapIdentity : sec;
        }
        summaryLine: {
            const prof = view.wifiProfile;
            if (!prof || !prof.found) return "Reading NetworkManager profile...";
            const parts = [];
            if (prof.ipv4Address) parts.push("IP " + prof.ipv4Address);
            if (prof.ipv4Gateway) parts.push("GW " + prof.ipv4Gateway);
            if (parts.length === 0) parts.push("IPv4 " + (prof.ipv4Method || "auto"));
            return parts.join(" · ");
        }
        primaryText: (view.detailNetwork && view.detailNetwork.connected) ? "Disconnect" : "Connect"
        dangerText: view.forgetArmed ? "Forget? Confirm" : "Forget Network"
        dangerArmed: view.forgetArmed
        onPrimaryClicked: {
            if (!view.detailNetwork) return;
            if (view.detailNetwork.connected) view.detailNetwork.disconnect();
            else view.detailNetwork.connect();
        }
        onDangerClicked: if (forgetArm.press(view.detailSsid, "forget", true)) view.forgetNetwork()
        onDangerLeft: forgetArm.pointerLeft()

        UiListRow {
            property bool hovered: false
            theme: view.theme
            icon: "autorenew"
            title: "Auto-connect"
            enabled: !!(view.wifiProfile && view.wifiProfile.found)
            current: hovered
            keyboardFocused: view.detailFocused
            onPointerMoved: { hovered = true; view.detailFocused = false; }
            onPointerLeft: hovered = false
            onClicked: view.toggleAutoconnect()
            UiSwitch {
                theme: view.theme
                checked: !!(view.wifiProfile && view.wifiProfile.autoconnect)
            }
        }
        UiListRow {
            theme: view.theme
            icon: "data_usage"
            title: "Metered"
            clickable: false
            UiSegmented {
                theme: view.theme
                items: ["Auto", "Yes", "No"]
                hPad: 10
                enabled: view.wifiProfile !== null && view.wifiProfile.found
                opacity: enabled ? 1.0 : 0.5
                currentIndex: {
                    const m = view.wifiProfile ? view.wifiProfile.metered : "unknown";
                    return m === "yes" ? 1 : m === "no" ? 2 : 0;
                }
                onItemSelected: idx => view.requestProfileSet(view.wifiProfile.uuid || view.detailSsid, "metered", ["unknown", "yes", "no"][idx])
            }
        }
        UiListRow {
            theme: view.theme
            icon: "fingerprint"
            title: "MAC"
            clickable: false
            UiSegmented {
                theme: view.theme
                items: ["Default", "Random", "Stable"]
                hPad: 8
                enabled: view.wifiProfile !== null && view.wifiProfile.found
                opacity: enabled ? 1.0 : 0.5
                currentIndex: {
                    const m = view.wifiProfile ? view.wifiProfile.macMode : "preserve";
                    return m === "random" ? 1 : m === "stable" ? 2 : 0;
                }
                onItemSelected: idx => view.requestProfileSet(view.wifiProfile.uuid || view.detailSsid, "macMode", ["preserve", "random", "stable"][idx])
            }
        }
        Item {
            width: parent.width
            height: 52
            // Custom DNS
            Column {
                x: 8
                width: parent.width - 16
                topPadding: 4
                spacing: 4

                Text {
                    text: "Custom DNS (empty = automatic)"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    font.weight: Font.Medium
                }

                Row {
                    width: parent.width
                    spacing: 6

                    UiTextField {
                        id: dnsInput
                        width: parent.width - dnsApplyBtn.width - 6
                        theme: view.theme
                        dense: true
                        fontSize: NotchMetrics.fontCaption
                        placeholder: "e.g. 1.1.1.1, 9.9.9.9"
                        onEscaped: {
                            clearFocus();
                            view.focusRestoreRequested();
                        }
                        onAccepted: {
                            if (view.wifiProfile && view.wifiProfile.found) {
                                view.requestProfileSet(
                                    view.wifiProfile.uuid || view.detailSsid,
                                    "dns",
                                    text.trim()
                                );
                            }
                        }
                    }

                    UiButton {
                        id: dnsApplyBtn
                        theme: view.theme
                        dense: true
                        main: true
                        text: "Save DNS"
                        enabled: view.wifiProfile !== null && view.wifiProfile.found
                        onClicked: view.requestProfileSet(
                            view.wifiProfile.uuid || view.detailSsid,
                            "dns",
                            dnsInput.text.trim()
                        )
                    }
                }
            }
        }
    }
}
