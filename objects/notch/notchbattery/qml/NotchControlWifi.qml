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
        if (viewMode === "detail") return 26 + 8 + 50 + 8 + 168 + 8 + 30;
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
            return [[
                { key: "␣/↵", label: (net && net.connected) ? "Disconnect" : "Connect" },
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
            if ((k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) && detailNetwork) {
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

    function openDetailFor(net) {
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

                delegate: Rectangle {
                    id: wifiRow
                    required property var modelData
                    required property int index
                    readonly property bool isEap: view.isEnterpriseSecurity(modelData.security)
                    readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index
                    width: ListView.view.width
                    height: 30
                    radius: 4
                    color: modelData.connected ? theme.softAccent
                        : (kbdFocused || wifiRowMouse.containsMouse) ? theme.softHover
                        : theme.softClear
                    Rectangle { visible: kbdFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 14; radius: 1; color: theme.accent }

                    MouseArea {
                        id: wifiRowMouse
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.right: wifiGearBtn.left
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const net = wifiRow.modelData;
                            view.selectIndex(wifiRow.index);
                            if (net.connected) {
                                // A click on the connected network opens its details;
                                // disconnecting is an explicit action there (or Space).
                                view.openDetailFor(net);
                            } else if (net.known || net.security === WifiSecurityType.Open) {
                                net.connect();
                            } else if (wifiRow.isEap) {
                                view.openEnterpriseFor(net.name, false);
                            } else {
                                view.pendingPskNetwork = net;
                                pskInput.text = "";
                                pskInput.focusField();
                            }
                        }
                    }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.right: wifiGearBtn.left
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        UiIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            theme: view.theme
                            name: wifiRow.modelData.connected ? "check"
                                : (wifiRow.modelData.security !== WifiSecurityType.Open ? "lock" : "wifi")
                            color: wifiRow.modelData.connected ? theme.accent : theme.fgMuted
                            size: 16
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(0, parent.width - 16 - 8 - wifiMeta.implicitWidth - 8)
                            text: wifiRow.modelData.name
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: wifiRow.modelData.connected ? Font.DemiBold : Font.Medium
                            elide: Text.ElideRight
                        }

                        Text {
                            id: wifiMeta
                            anchors.verticalCenter: parent.verticalCenter
                            text: {
                                const sig = Math.round(wifiRow.modelData.signalStrength * 100) + "%";
                                if (wifiRow.modelData.connected) return "Connected · " + sig;
                                if (wifiRow.modelData.stateChanging) return "...";
                                if (wifiRow.modelData.known) return "Saved · " + sig;
                                return view.securityLabel(wifiRow.modelData.security) + " · " + sig;
                            }
                            color: wifiRow.modelData.connected ? theme.accent : theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            font.weight: Font.Medium
                        }
                    }

                    // Per-network settings / enterprise action button
                    Item {
                        id: wifiGearBtn
                        anchors.right: parent.right
                        anchors.rightMargin: 4
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26
                        height: 26

                        Rectangle {
                            anchors.centerIn: parent
                            width: 22
                            height: 22
                            radius: 6
                            color: wifiGearMouse.containsMouse ? theme.softHover : theme.softClear

                            UiIcon {
                                anchors.centerIn: parent
                                theme: view.theme
                                name: "chevron_right"
                                color: (wifiGearMouse.containsMouse || wifiRowMouse.containsMouse || wifiRow.kbdFocused) ? theme.fg : theme.fgMuted
                                opacity: (wifiGearMouse.containsMouse || wifiRowMouse.containsMouse || wifiRow.kbdFocused) ? 1.0 : 0.55
                                size: 16
                                Behavior on opacity { NumberAnimation { duration: 130 } }
                            }
                        }

                        MouseArea {
                            id: wifiGearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const net = wifiRow.modelData;
                                if (net.known || net.connected) {
                                    view.openDetailFor(net);
                                } else if (wifiRow.isEap) {
                                    view.openEnterpriseFor(net.name, false);
                                } else {
                                    view.pendingPskNetwork = net;
                                    pskInput.text = "";
                                    pskInput.focusField();
                                }
                            }
                        }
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
    Column {
        anchors.fill: parent
        visible: view.viewMode === "detail"
        spacing: 8

        Item {
            width: parent.width
            height: 26

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: (view.detailSsid || "Network") + " · Settings"
                color: theme.accent
                font.family: theme.uiFontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
                font.letterSpacing: 0
                elide: Text.ElideRight
                width: parent.width
            }
        }

        // Connection metadata summary
        Rectangle {
            width: parent.width
            height: 50
            radius: 12
            color: theme.softCard

            Column {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 8
                anchors.bottomMargin: 8
                spacing: 3

                Row {
                    width: parent.width
                    spacing: 8

                    Text {
                        text: view.wifiProfile && view.wifiProfile.found
                            ? (view.wifiProfile.security || "open").toUpperCase() // audit-ok: WPA acronyms
                            : "LOADING..."
                        color: theme.accent
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        font.weight: Font.Bold
                    }

                    Text {
                        visible: view.wifiProfile && view.wifiProfile.eapIdentity
                        text: view.wifiProfile ? ("· " + view.wifiProfile.eapIdentity) : ""
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        elide: Text.ElideRight
                    }
                }

                Text {
                    width: parent.width
                    text: {
                        const p = view.wifiProfile;
                        if (!p || !p.found) return "Reading NetworkManager profile...";
                        const parts = [];
                        if (p.ipv4Address) parts.push("IP " + p.ipv4Address);
                        if (p.ipv4Gateway) parts.push("GW " + p.ipv4Gateway);
                        if (parts.length === 0) parts.push("IPv4 " + (p.ipv4Method || "auto"));
                        return parts.join(" · ");
                    }
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    elide: Text.ElideRight
                }
            }
        }

        // Editable NetworkManager settings card
        Rectangle {
            width: parent.width
            height: 168
            radius: 12
            color: theme.cardFill

            Column {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 8
                anchors.bottomMargin: 8
                spacing: 6

                // Auto-connect
                Item {
                    id: autoConnRow
                    width: parent.width
                    height: 24
                    readonly property bool isOn: view.wifiProfile && view.wifiProfile.autoconnect
                    readonly property bool canEdit: view.wifiProfile !== null && view.wifiProfile.found

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Auto-connect"
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: Font.Medium
                    }

                    UiSwitch {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        theme: view.theme
                        checked: autoConnRow.isOn
                        enabled: autoConnRow.canEdit
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: autoConnRow.canEdit
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: view.requestProfileSet(
                            view.wifiProfile.uuid || view.detailSsid,
                            "autoconnect",
                            autoConnRow.isOn ? "no" : "yes"
                        )
                    }
                }

                // Metered
                Item {
                    width: parent.width
                    height: 30

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Metered"
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: Font.Medium
                    }

                    UiSegmented {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        theme: view.theme
                        items: ["Auto", "Yes", "No"]
                        hPad: 10
                        enabled: view.wifiProfile !== null && view.wifiProfile.found
                        opacity: enabled ? 1.0 : 0.5
                        currentIndex: {
                            const m = view.wifiProfile ? view.wifiProfile.metered : "unknown";
                            if (m === "yes") return 1;
                            if (m === "no") return 2;
                            return 0;
                        }
                        onItemSelected: idx => {
                            const ids = ["unknown", "yes", "no"];
                            view.requestProfileSet(
                                view.wifiProfile.uuid || view.detailSsid,
                                "metered",
                                ids[idx]
                            );
                        }
                    }
                }

                // MAC privacy
                Item {
                    width: parent.width
                    height: 30

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        text: "MAC Address"
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: Font.Medium
                    }

                    UiSegmented {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        theme: view.theme
                        items: ["Default", "Random", "Stable"]
                        hPad: 8
                        enabled: view.wifiProfile !== null && view.wifiProfile.found
                        opacity: enabled ? 1.0 : 0.5
                        currentIndex: {
                            const m = view.wifiProfile ? view.wifiProfile.macMode : "preserve";
                            if (m === "random") return 1;
                            if (m === "stable") return 2;
                            return 0;
                        }
                        onItemSelected: idx => {
                            const ids = ["preserve", "random", "stable"];
                            view.requestProfileSet(
                                view.wifiProfile.uuid || view.detailSsid,
                                "macMode",
                                ids[idx]
                            );
                        }
                    }
                }

                // Custom DNS
                Column {
                    width: parent.width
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

        // Bottom actions: Connect/Disconnect + Forget
        Row {
            width: parent.width
            spacing: 8

            UiButton {
                width: (parent.width - 8) / 2
                theme: view.theme
                dense: false
                main: true
                text: (view.detailNetwork && view.detailNetwork.connected) ? "Disconnect" : "Connect"
                onClicked: {
                    if (view.detailNetwork) {
                        if (view.detailNetwork.connected) view.detailNetwork.disconnect();
                        else view.detailNetwork.connect();
                    }
                }
            }

            Item {
                width: (parent.width - 8) / 2
                height: 30

                HoverHandler {
                    onHoveredChanged: if (!hovered) forgetArm.pointerLeft()
                }

                UiButton {
                    anchors.fill: parent
                    theme: view.theme
                    dense: false
                    danger: true
                    armed: view.forgetArmed
                    icon: "delete"
                    text: view.forgetArmed ? "Forget? Confirm" : "Forget Network"
                    onClicked: {
                        if (forgetArm.press(view.detailSsid, "forget", true)) view.forgetNetwork();
                    }
                }
            }
        }
    }
}
