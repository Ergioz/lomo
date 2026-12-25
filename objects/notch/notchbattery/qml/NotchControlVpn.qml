// Generic VPN Control Center sub-view for the notch:
//   - Service picker (`""`): choose a VPN provider (currently NordVPN).
//   - NordVPN view (`"nordvpn"`):
//       * Sign-in card when logged out (`nordvpn login` / `nordvpn account`).
//       * Live connection hero card, inline error banner, Locations/Groups/Settings.
//       * Essential NordVPN 6.0.2 toggles (Protocol, Kill Switch, Auto-connect,
//         LAN Discovery, Real-time protection) + Account Log out + Open GUI button.
import QtQuick
import Quickshell
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var theme
    property bool vpnAvailable: true
    property bool vpnConnected: false
    property string vpnStatus: ""
    property string vpnLocation: ""
    property string vpnServer: ""
    property string vpnIp: ""
    property string vpnTechnology: ""
    property bool vpnBusy: false
    property var countries: []
    property var cities: []
    property string citiesCountry: ""
    property var groups: []
    property var settings: ({
        available: false,
        technology: "",
        protocol: "",
        killSwitch: false,
        autoConnect: false,
        lanDiscovery: false,
        threatProtectionLite: false,
        meshnet: false,
        error: ""
    })

    property var account: ({
        available: false,
        loggedIn: false,
        email: "",
        service: "",
        loginUrl: "",
        message: "",
        error: ""
    })
    property string errorMessage: ""

    signal toggleVpn()
    signal connectTarget(string target)
    signal requestAccount()
    signal requestLogin()
    signal requestLogout()
    signal clearError()
    signal requestCountries()
    signal requestCities(string country)
    signal requestGroups()
    signal requestSettings()
    signal requestSetSetting(string key, string value)
    signal focusRestoreRequested()

    // "" (service picker) | "nordvpn"
    property string activeService: ""
    // "locations" | "groups" | "settings"
    property string activeSection: "locations"
    property string searchQuery: ""
    property string citySearchQuery: ""
    property string selectedCountryTarget: ""
    property string selectedCountryLabel: ""
    // :focus-visible rule (entry `interaction-states`): no keyboard focus bar on open.
    property int selectedIndex: -1
    property bool keyNav: false
    property point lastPointerPos: Qt.point(-1, -1)
    property int loginFocusRow: 0
    property int settingsFocusRow: 0
    property int settingsTechCol: 0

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

    readonly property bool needsLogin: activeService === "nordvpn" && account && account.available && !account.loggedIn
    readonly property string effectiveError: errorMessage !== "" ? errorMessage : ((settings && settings.error) ? settings.error : "")

    // Dynamic body height so cards hug their content instead of leaving dead empty space.
    readonly property real preferredBodyHeight: {
        const errH = effectiveError !== "" ? 34 : 0;
        if (activeService === "") {
            // Section caption (14) + gap (6) + card (6 + 30 + 6 = 42)
            return 14 + 6 + 42;
        }
        if (needsLogin) {
            // Error banner + compact 2-row login list (6 + 30 + 4 + 30 + 6 = 76)
            return errH + 76;
        }
        const top = errH + 54 + 8 + 30 + 8; // optional error + hero + gap + tabs + gap
        if (activeSection === "locations") {
            if (selectedCountryTarget !== "") {
                const rows = Math.max(1, filteredCities.length);
                return Math.min(300, top + 26 + 6 + 30 + 6 + rows * 33 + 12);
            }
            const rows = Math.max(1, filteredCountries.length);
            return Math.min(300, top + 30 + 6 + rows * 33 + 12);
        }
        if (activeSection === "groups") {
            const rows = Math.max(1, (groups && groups.length) ? groups.length : 1);
            return Math.min(300, top + rows * 33 + 12);
        }
        // settings
        return Math.min(316, top + vpnSettingsCol.implicitHeight + 16);
    }

    readonly property var fallbackCountries: [
        { label: "Switzerland",   target: "Switzerland" },
        { label: "Italy",         target: "Italy" },
        { label: "Netherlands",   target: "Netherlands" },
        { label: "Germany",       target: "Germany" },
        { label: "United States", target: "United_States" }
    ]

    readonly property var filteredCountries: {
        const src = (countries && countries.length > 0) ? countries : fallbackCountries;
        const q = (searchQuery || "").trim().toLowerCase();
        const out = [];
        if (!q) {
            out.push({ label: "Fastest Server", target: "", isFastest: true });
        }
        for (let i = 0; i < src.length; i++) {
            const c = src[i];
            if (!q || (c.label || "").toLowerCase().indexOf(q) >= 0) {
                out.push({ label: c.label, target: c.target, isFastest: false });
            }
        }
        return out;
    }

    readonly property var filteredCities: {
        const src = (citiesCountry === selectedCountryTarget && cities) ? cities : [];
        const q = (citySearchQuery || "").trim().toLowerCase();
        if (!q) return src;
        const out = [];
        for (let i = 0; i < src.length; i++) {
            const c = src[i];
            if ((c.label || "").toLowerCase().indexOf(q) >= 0) {
                out.push(c);
            }
        }
        return out;
    }

    function ensureSettingsRowVisible() {
        const rowY = settingsFocusRow * 38;
        if (rowY < vpnSettingsFlick.contentY) {
            vpnSettingsFlick.contentY = rowY;
        } else if (rowY + 34 > vpnSettingsFlick.contentY + vpnSettingsFlick.height) {
            vpnSettingsFlick.contentY = Math.max(0, rowY + 34 - vpnSettingsFlick.height);
        }
    }

    function selectService(id) {
        activeService = id;
        clearError();
        if (id === "nordvpn") {
            requestAccount();
            requestSettings();
        }
    }

    // Kill Switch cuts all traffic while the VPN is down: enabling it takes two steps.
    NotchArm { id: killArm }
    readonly property bool killSwitchArmed: killArm.armed

    readonly property bool searchFocused: vpnSearchInput.inputActiveFocus || vpnCitySearchInput.inputActiveFocus

    // Shortcut rows for the section and state (search focus, city list, settings row).
    readonly property var hintRows: {
        if (activeService === "") {
            return [[{ key: "↵/␣", label: "Open" }, { key: "Esc", label: "Back" }]];
        }
        if (needsLogin) {
            return [[{ key: "↑↓", label: "Move" }, { key: "↵/␣", label: "Open" }, { key: "Esc", label: "Services" }]];
        }
        if (searchFocused) {
            return NotchFormat.searchHintRows("Clear");
        }
        let first = [{ key: "↑↓", label: "Move" }];
        if (activeSection === "locations" && selectedCountryTarget === "") {
            first.push({ key: "␣", label: "Connect" }, { key: "↵", label: "Open" }, { key: "/", label: "Search" });
        } else if (activeSection === "locations") {
            first.push({ key: "␣/↵", label: "Connect" }, { key: "⌫", label: "Countries" }, { key: "/", label: "Search" });
        } else if (activeSection === "groups") {
            first.push({ key: "␣/↵", label: "Connect" });
        } else if (settings && settings.available) {
            if (settingsFocusRow === 0) first.push({ key: "←→", label: "Pick" });
            first.push({ key: "␣/↵", label: killSwitchArmed ? "Confirm" : (settingsFocusRow === 0 ? "Apply" : "Toggle") });
        }
        const second = [{ key: "1-3", label: "Section" }];
        if (vpnAvailable && !vpnBusy) second.push({ key: "Q", label: vpnConnected ? "Disconnect" : "Quick" });
        second.push({ key: "R", label: "Refresh" }, { key: "Esc", label: killSwitchArmed ? "Cancel" : "Back" });
        return [first, second];
    }

    function toggleKillSwitch(byPointer) {
        if (!settings || !settings.available) return;
        if (settings.killSwitch) {
            killArm.disarm();
            requestSetSetting("killswitch", "off");
            return;
        }
        if (killArm.press("killswitch", "enable", !!byPointer)) requestSetSetting("killswitch", "on");
    }

    function resetState() {
        killArm.disarm();
        activeService = vpnConnected ? "nordvpn" : "";
        activeSection = "locations";
        searchQuery = "";
        citySearchQuery = "";
        selectedCountryTarget = "";
        selectedCountryLabel = "";
        selectedIndex = 0;
        loginFocusRow = 0;
        settingsFocusRow = 0;
        settingsTechCol = 0;
    }

    function switchSection(sec) {
        activeSection = sec;
        selectedIndex = 0;
        loginFocusRow = 0;
        settingsFocusRow = 0;
        settingsTechCol = 0;
        if (sec === "locations" && countries.length === 0) requestCountries();
        else if (sec === "groups" && groups.length === 0) requestGroups();
        else if (sec === "settings") requestSettings();
    }

    function handleKeyPressed(event) {
        const k = event.key;
        if (activeService === "") {
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
                selectService("nordvpn");
                return true;
            }
            return false;
        }
        if (needsLogin) {
            if (k === Qt.Key_Down || k === Qt.Key_Up) {
                loginFocusRow = loginFocusRow === 0 ? 1 : 0;
                return true;
            }
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
                if (loginFocusRow === 0) view.requestLogin();
                else if (!RuntimeMode.preview) Quickshell.execDetached(["nordvpn-gui"]);
                return true;
            }
            return false;
        }
        if (vpnSearchInput.inputActiveFocus || vpnCitySearchInput.inputActiveFocus) return false;
        // One-shot keys act once; only focus movement and the technology picker repeat.
        if (event.isAutoRepeat && !NotchFormat.isNavKey(k)) return true;
        if (!(k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter)) killArm.disarm();
        if (k === Qt.Key_Tab) {
            const order = ["locations", "groups", "settings"];
            const next = order[(order.indexOf(activeSection) + 1) % order.length];
            switchSection(next);
            return true;
        }
        if (k === Qt.Key_1) { switchSection("locations"); return true; }
        if (k === Qt.Key_2) { switchSection("groups"); return true; }
        if (k === Qt.Key_3) { switchSection("settings"); return true; }
        if (k === Qt.Key_Q && vpnAvailable && !vpnBusy) {
            toggleVpn();
            return true;
        }
        if (k === Qt.Key_Slash && activeSection === "locations") {
            if (selectedCountryTarget === "") vpnSearchInput.focusField();
            else vpnCitySearchInput.focusField();
            return true;
        }
        if (k === Qt.Key_R) {
            if (activeSection === "locations") requestCountries();
            else if (activeSection === "groups") requestGroups();
            else requestSettings();
            return true;
        }

        if (activeSection === "locations" && selectedCountryTarget === "") {
            const count = filteredCountries.length;
            if (k === Qt.Key_Up && selectedIndex === 0) {
                keyNav = false;
                selectedIndex = -1;
                vpnSearchInput.focusField();
                return true;
            }
            if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
                keyNav = true;
                if (selectedIndex < 0) selectedIndex = (k === Qt.Key_Down) ? 0 : (count - 1);
                else selectedIndex = (k === Qt.Key_Down) ? (selectedIndex + 1) % count : (selectedIndex - 1 + count) % count;
                vpnCountriesList.positionViewAtIndex(selectedIndex, ListView.Contain);
                return true;
            }
            if (count > 0 && selectedIndex >= 0 && selectedIndex < count) {
                const item = filteredCountries[selectedIndex];
                if (k === Qt.Key_Space) {
                    connectTarget(item.target);
                    return true;
                }
                if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                    if (item.isFastest) {
                        connectTarget(item.target);
                    } else {
                        selectedCountryTarget = item.target;
                        selectedCountryLabel = item.label;
                        citySearchQuery = "";
                        selectedIndex = 0;
                        requestCities(item.target);
                    }
                    return true;
                }
            }
        } else if (activeSection === "locations" && selectedCountryTarget !== "") {
            if (k === Qt.Key_Backspace) {
                selectedCountryTarget = "";
                selectedCountryLabel = "";
                citySearchQuery = "";
                selectedIndex = 0;
                return true;
            }
            if (k === Qt.Key_Up && selectedIndex === 0) {
                keyNav = false;
                selectedIndex = -1;
                vpnCitySearchInput.focusField();
                return true;
            }
            const list = filteredCities;
            const count = list.length;
            if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
                keyNav = true;
                if (selectedIndex < 0) selectedIndex = (k === Qt.Key_Down) ? 0 : (count - 1);
                else selectedIndex = (k === Qt.Key_Down) ? (selectedIndex + 1) % count : (selectedIndex - 1 + count) % count;
                vpnCitiesList.positionViewAtIndex(selectedIndex, ListView.Contain);
                return true;
            }
            if (count > 0 && selectedIndex >= 0 && selectedIndex < count && (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)) {
                connectTarget(list[selectedIndex].target);
                return true;
            }
        } else if (activeSection === "groups") {
            const count = groups ? groups.length : 0;
            if (count > 0 && (k === Qt.Key_Down || k === Qt.Key_Up)) {
                keyNav = true;
                if (selectedIndex < 0) selectedIndex = (k === Qt.Key_Down) ? 0 : (count - 1);
                else selectedIndex = (k === Qt.Key_Down) ? (selectedIndex + 1) % count : (selectedIndex - 1 + count) % count;
                vpnGroupsList.positionViewAtIndex(selectedIndex, ListView.Contain);
                return true;
            }
            if (count > 0 && selectedIndex >= 0 && selectedIndex < count && (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)) {
                connectTarget(groups[selectedIndex].target);
                return true;
            }
        } else if (activeSection === "settings") {
            if (k === Qt.Key_Down) {
                settingsFocusRow = (settingsFocusRow + 1) % 5;
                ensureSettingsRowVisible();
                return true;
            }
            if (k === Qt.Key_Up) {
                settingsFocusRow = (settingsFocusRow + 4) % 5;
                ensureSettingsRowVisible();
                return true;
            }
            if (k === Qt.Key_Left && settingsFocusRow === 0) {
                settingsTechCol = (settingsTechCol + 2) % 3;
                return true;
            }
            if (k === Qt.Key_Right && settingsFocusRow === 0) {
                settingsTechCol = (settingsTechCol + 1) % 3;
                return true;
            }
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
                if (settings && settings.available) {
                    if (settingsFocusRow === 0) {
                        const protos = ["nordlynx", "openvpn_udp", "openvpn_tcp"];
                        requestSetSetting("protocol", protos[settingsTechCol]);
                    } else if (settingsFocusRow === 1) {
                        toggleKillSwitch(false);
                    } else if (settingsFocusRow === 2) {
                        requestSetSetting("autoconnect", settings.autoConnect ? "off" : "on");
                    } else if (settingsFocusRow === 3) {
                        requestSetSetting("lan-discovery", settings.lanDiscovery ? "off" : "on");
                    } else if (settingsFocusRow === 4) {
                        requestSetSetting("protection", settings.threatProtectionLite ? "off" : "on");
                    }
                }
                return true;
            }
        }
        return false;
    }

    function handleEscape() {
        if (killArm.armed) {
            killArm.disarm();
            return true;
        }
        if (selectedCountryTarget !== "") {
            if (citySearchQuery !== "") {
                citySearchQuery = "";
                selectedIndex = 0;
                focusRestoreRequested();
                return true;
            }
            selectedCountryTarget = "";
            selectedCountryLabel = "";
            citySearchQuery = "";
            selectedIndex = 0;
            return true;
        }
        if (searchQuery !== "") {
            searchQuery = "";
            selectedIndex = 0;
            focusRestoreRequested();
            return true;
        }
        if (activeSection !== "locations") {
            activeSection = "locations";
            selectedIndex = 0;
            return true;
        }
        if (activeService !== "") {
            activeService = "";
            clearError();
            return true;
        }
        return false;
    }

    // =========================================================================
    // SERVICE PICKER (activeService === "")
    // =========================================================================
    Column {
        anchors.fill: parent
        visible: view.activeService === ""
        spacing: 6

        Text {
            text: "Services"
            color: theme.fgMuted
            font.family: theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
            font.letterSpacing: 0
        }

        Rectangle {
            width: parent.width
            height: 42
            radius: 12
            color: theme.cardFill

            Column {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 4

                Rectangle {
                    id: nordServiceRow
                    width: parent.width
                    height: 30
                    radius: 6
                    scale: nordSvcMouse.pressed ? 0.98 : 1.0
                    color: view.vpnConnected ? theme.softAccent
                        : (nordSvcMouse.containsMouse || view.keyNav) ? theme.softHover
                        : theme.softClear
                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        visible: nordSvcMouse.pressed
                        color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                    }
                    Rectangle { visible: view.keyNav; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 14; radius: 1; color: theme.accent }
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        UiIcon {
                            theme: view.theme
                            name: "shield"
                            size: 16
                            color: view.vpnConnected ? theme.accentFg : theme.accent
                        }

                        Text {
                            text: "NordVPN"
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: Font.DemiBold
                        }
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        Text {
                            text: {
                                if (!view.vpnAvailable) return "Unavailable";
                                if (view.vpnConnected) return "Connected";
                                if (view.account && view.account.available && !view.account.loggedIn) return "Sign in";
                                return view.account && view.account.loggedIn ? "Signed in" : "Open";
                            }
                            color: view.vpnConnected ? theme.accent : theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            font.weight: Font.Medium
                        }

                        UiIcon {
                            theme: view.theme
                            name: "chevron_right"
                            size: 16
                            color: theme.fgMuted
                        }
                    }

                    MouseArea {
                        id: nordSvcMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: view.selectService("nordvpn")
                    }
                }
            }
        }
    }

    // =========================================================================
    // NORDVPN LOGIN SCREEN (activeService === "nordvpn" && needsLogin)
    // =========================================================================
    Column {
        anchors.fill: parent
        visible: view.needsLogin
        spacing: 8

        Rectangle {
            visible: view.effectiveError !== ""
            width: parent.width
            height: 26
            radius: 6
            color: theme.softDanger

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.right: loginErrClose.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                text: view.effectiveError
                color: theme.danger
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
                elide: Text.ElideRight
            }

            UiIconButton {
                id: loginErrClose
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                icon: "close"
                label: "Dismiss"
                dense: true
                onClicked: view.clearError()
            }
        }

        Rectangle {
            width: parent.width
            height: 76
            radius: 12
            color: theme.cardFill

            Column {
                anchors.fill: parent
                anchors.margins: 6
                spacing: 4

                Rectangle {
                    width: parent.width
                    height: 30
                    radius: 6
                    scale: loginBrowserMouse.pressed ? 0.98 : 1.0
                    color: ((view.keyNav && view.loginFocusRow === 0) || loginBrowserMouse.containsMouse) ? theme.softHover : theme.softClear
                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        visible: loginBrowserMouse.pressed
                        color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                    }
                    Rectangle { visible: view.keyNav && view.loginFocusRow === 0; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 14; radius: 1; color: theme.accent }
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        UiIcon { theme: view.theme; name: "login"; size: 16; color: theme.accent }
                        Text {
                            text: "Log in in browser"
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: Font.DemiBold
                        }
                    }

                    UiIcon {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        theme: view.theme
                        name: "chevron_right"
                        size: 16
                        color: theme.fgMuted
                    }

                    MouseArea {
                        id: loginBrowserMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: view.loginFocusRow = 0
                        onClicked: view.requestLogin()
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 30
                    radius: 6
                    scale: loginAppMouse.pressed ? 0.98 : 1.0
                    color: ((view.keyNav && view.loginFocusRow === 1) || loginAppMouse.containsMouse) ? theme.softHover : theme.softClear
                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        visible: loginAppMouse.pressed
                        color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                    }
                    Rectangle { visible: view.keyNav && view.loginFocusRow === 1; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 14; radius: 1; color: theme.accent }
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    Row {
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        UiIcon { theme: view.theme; name: "open_in_new"; size: 16; color: theme.fgMuted }
                        Text {
                            text: "Open NordVPN app"
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: Font.Medium
                        }
                    }

                    UiIcon {
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        theme: view.theme
                        name: "chevron_right"
                        size: 16
                        color: theme.fgMuted
                    }

                    MouseArea {
                        id: loginAppMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: view.loginFocusRow = 1
                        onClicked: {
                            if (!RuntimeMode.preview) Quickshell.execDetached(["nordvpn-gui"]);
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // NORDVPN MAIN VIEW (activeService === "nordvpn" && !needsLogin)
    // =========================================================================
    Column {
        anchors.fill: parent
        visible: view.activeService === "nordvpn" && !view.needsLogin
        spacing: 8

        // Inline error banner (never fail silently)
        Rectangle {
            visible: view.effectiveError !== ""
            width: parent.width
            height: 26
            radius: 6
            color: theme.softDanger

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.right: errCloseBtn.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                text: view.effectiveError
                color: theme.danger
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
                elide: Text.ElideRight
            }

            UiIconButton {
                id: errCloseBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                icon: "close"
                label: "Dismiss"
                dense: true
                onClicked: view.clearError()
            }
        }

        // Hero Status Card
        Rectangle {
            width: parent.width
            height: 54
            radius: 12
            color: view.vpnConnected ? theme.softAccent : theme.softCard

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.right: vpnActionBtn.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3

                Text {
                    width: parent.width
                    text: {
                        if (view.vpnBusy) return "Working...";
                        if (!view.vpnAvailable) return "NordVPN Unavailable";
                        if (view.vpnConnected) return view.vpnLocation || "Connected";
                        return view.vpnStatus || "Disconnected";
                    }
                    color: view.vpnConnected ? theme.accent : theme.fg
                    font.family: theme.uiFontFamily
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    elide: Text.ElideRight
                }

                Text {
                    width: parent.width
                    text: {
                        if (!view.vpnConnected) return "Choose a country, city, or specialty group";
                        const parts = [];
                        if (view.vpnIp) parts.push(view.vpnIp);
                        if (view.vpnTechnology) parts.push(view.vpnTechnology);
                        if (view.vpnServer) parts.push(view.vpnServer);
                        return parts.length > 0 ? parts.join(" · ") : "Protected";
                    }
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    elide: Text.ElideRight
                }
            }

            NotchIconButton {
                id: vpnActionBtn
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                theme: view.theme
                icon: view.vpnConnected ? "power" : "bolt"
                label: view.vpnConnected ? "Disconnect" : "Quick connect"
                keys: "Q"
                tone: view.vpnConnected ? "danger" : "accent"
                emphasis: !view.vpnConnected
                available: view.vpnAvailable && !view.vpnBusy
                onClicked: view.toggleVpn()
            }
        }

        // Section Tabs: Locations | Groups | Settings
        Rectangle {
            width: parent.width
            height: 30
            radius: 6
            color: theme.softDeep

            Row {
                anchors.fill: parent
                anchors.margins: 3
                spacing: 3

                Repeater {
                    model: [
                        { id: "locations", label: "Locations", key: "1" },
                        { id: "groups",    label: "Groups",    key: "2" },
                        { id: "settings",  label: "Settings",  key: "3" }
                    ]
                    delegate: Rectangle {
                        id: segTab
                        required property var modelData
                        readonly property bool selected: view.activeSection === modelData.id
                        width: (parent.width - 6) / 3
                        height: parent.height
                        radius: 4
                        color: selected ? theme.softCard
                            : segMouse.containsMouse ? theme.softHover
                            : theme.softClear

                        Behavior on color { ColorAnimation { duration: 130 } }

                        Text {
                            anchors.centerIn: parent
                            text: segTab.modelData.label
                            color: segTab.selected ? theme.accent : theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                            font.weight: segTab.selected ? Font.Bold : Font.Medium
                        }

                        MouseArea {
                            id: segMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: view.switchSection(segTab.modelData.id)
                        }
                    }
                }
            }
        }

        // =====================================================================
        // SECTION 1: LOCATIONS (Countries + City Drill-down)
        // =====================================================================
        Column {
            visible: view.activeSection === "locations"
            width: parent.width
            height: parent.height - 54 - 30 - 16 - (view.effectiveError !== "" ? 34 : 0)
            spacing: 6

            // Country search bar (when at top country list)
            UiTextField {
                id: vpnSearchInput
                visible: view.selectedCountryTarget === ""
                width: parent.width
                theme: view.theme
                dense: true
                icon: "search"
                shortcutKey: "/"
                placeholder: "Search " + (view.countries.length > 0 ? view.countries.length + " countries..." : "countries...")
                text: view.searchQuery
                onTextChanged: {
                    view.searchQuery = text;
                    view.selectedIndex = -1;
                    view.keyNav = false;
                }
                onDownPressed: {
                    clearFocus();
                    view.keyNav = view.filteredCountries.length > 0;
                    view.selectedIndex = view.filteredCountries.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
                onAccepted: {
                    clearFocus();
                    view.keyNav = view.filteredCountries.length > 0;
                    view.selectedIndex = view.filteredCountries.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
                onEscaped: {
                    clearFocus();
                    view.searchQuery = "";
                    view.selectedIndex = -1;
                    view.keyNav = false;
                    view.focusRestoreRequested();
                }
            }

            // City drill-down header (when a country is selected)
            Item {
                visible: view.selectedCountryTarget !== ""
                width: parent.width
                height: 26

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    NotchPill {

                        theme: view.theme
                        icon: "chevron_left"
                        label: "Countries"
                        onClicked: {
                            view.selectedCountryTarget = "";
                            view.selectedCountryLabel = "";
                            view.citySearchQuery = "";
                            view.selectedIndex = 0;
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: view.selectedCountryLabel
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: Font.Bold
                    }
                }

                NotchPill {

                    theme: view.theme
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    label: "Fastest in " + view.selectedCountryLabel
                    active: true
                    enabledBtn: !view.vpnBusy
                    onClicked: view.connectTarget(view.selectedCountryTarget)
                }
            }

            // City search bar (when drilled into a country)
            UiTextField {
                id: vpnCitySearchInput
                visible: view.selectedCountryTarget !== ""
                width: parent.width
                theme: view.theme
                dense: true
                icon: "search"
                shortcutKey: "/"
                placeholder: "Search cities..."
                text: view.citySearchQuery
                onTextChanged: {
                    view.citySearchQuery = text;
                    view.selectedIndex = -1;
                    view.keyNav = false;
                }
                onDownPressed: {
                    clearFocus();
                    view.keyNav = view.filteredCities.length > 0;
                    view.selectedIndex = view.filteredCities.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
                onAccepted: {
                    clearFocus();
                    view.keyNav = view.filteredCities.length > 0;
                    view.selectedIndex = view.filteredCities.length > 0 ? 0 : -1;
                    view.focusRestoreRequested();
                }
                onEscaped: {
                    clearFocus();
                    view.citySearchQuery = "";
                    view.selectedIndex = -1;
                    view.keyNav = false;
                    view.focusRestoreRequested();
                }
            }

            // Country List
            Rectangle {
                visible: view.selectedCountryTarget === ""
                width: parent.width
                height: parent.height - 36
                radius: 12
                color: theme.cardFill

                ListView {
                    id: vpnCountriesList
                    anchors.fill: parent
                    anchors.margins: 6
                    model: view.filteredCountries
                    clip: true
                    spacing: 3
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        id: cRow
                        required property var modelData
                        required property int index
                        readonly property bool isCurrent: view.vpnConnected
                            && !modelData.isFastest
                            && view.vpnLocation.toLowerCase().indexOf((modelData.label || "").toLowerCase()) >= 0
                        // One focus bar at a time: the list's while the search box is not focused.
                        readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index && !vpnSearchInput.inputActiveFocus
                        width: ListView.view.width
                        height: 30
                        radius: 6
                        color: isCurrent ? theme.softAccent
                            : (kbdFocused || cRowMouse.containsMouse) ? theme.softHover
                            : theme.softClear
                        Rectangle { visible: cRow.kbdFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 14; radius: 1; color: theme.accent }

                        MouseArea {
                            id: cRowMouse
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            anchors.right: cCitiesBtn.visible ? cCitiesBtn.left : parent.right
                            hoverEnabled: true
                            enabled: !view.vpnBusy
                            cursorShape: Qt.PointingHandCursor
                            onClicked: view.connectTarget(cRow.modelData.target)
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.right: cCitiesBtn.visible ? cCitiesBtn.left : parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            UiIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                theme: view.theme
                                name: cRow.isCurrent ? "check" : (cRow.modelData.isFastest ? "bolt" : "public")
                                color: cRow.isCurrent ? theme.accent : theme.fgMuted
                                size: 16
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 24
                                text: cRow.modelData.label
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontBody
                                font.weight: cRow.isCurrent ? Font.Bold : Font.Medium
                                elide: Text.ElideRight
                            }
                        }

                        // Cities drill-down button
                        Item {
                            id: cCitiesBtn
                            visible: !cRow.modelData.isFastest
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
                                color: cCitiesMouse.containsMouse ? theme.softHover : theme.softClear

                                UiIcon {
                                    anchors.centerIn: parent
                                    theme: view.theme
                                    name: "chevron_right"
                                    color: (cCitiesMouse.containsMouse || cRowMouse.containsMouse || cRow.kbdFocused) ? theme.fg : theme.fgMuted
                                    opacity: (cCitiesMouse.containsMouse || cRowMouse.containsMouse || cRow.kbdFocused) ? 1.0 : 0.55
                                    size: 16
                                    Behavior on opacity { NumberAnimation { duration: 130 } }
                                }
                            }

                            MouseArea {
                                id: cCitiesMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    view.selectedCountryTarget = cRow.modelData.target;
                                    view.selectedCountryLabel = cRow.modelData.label;
                                    view.citySearchQuery = "";
                                    view.selectedIndex = 0;
                                    view.requestCities(cRow.modelData.target);
                                }
                            }

                            // Tooltip (entry `tooltip`): 500 ms delay on pointer hover.
                            property bool tipShown: false
                            readonly property bool wantTip: cCitiesMouse.containsMouse
                            onWantTipChanged: {
                                cityTipWait.stop();
                                if (!wantTip) tipShown = false;
                                else cityTipWait.start();
                            }
                            Timer {
                                id: cityTipWait
                                interval: 500
                                onTriggered: cCitiesBtn.tipShown = cCitiesBtn.wantTip
                            }
                            UiTooltip {
                                theme: view.theme
                                shown: cCitiesBtn.tipShown && cCitiesBtn.wantTip
                                label: "Cities"
                                keys: "↵"
                                anchorX: 0
                                anchorY: 0
                                anchorW: cCitiesBtn.width
                                anchorH: cCitiesBtn.height
                            }
                        }
                    }
                }

                UiScrollbar {
                    theme: view.theme
                    target: vpnCountriesList
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.topMargin: 6
                    anchors.bottomMargin: 6
                }
            }

            // Cities List (when drilled into a country)
            Rectangle {
                visible: view.selectedCountryTarget !== ""
                width: parent.width
                height: parent.height - 68
                radius: 12
                color: theme.cardFill

                ListView {
                    id: vpnCitiesList
                    anchors.fill: parent
                    anchors.margins: 6
                    model: view.filteredCities
                    clip: true
                    spacing: 3
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        id: cityRow
                        required property var modelData
                        required property int index
                        readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index && !vpnCitySearchInput.inputActiveFocus
                        width: ListView.view.width
                        height: 30
                        radius: 6
                        color: (kbdFocused || cityMouse.containsMouse) ? theme.softHover : theme.softClear
                        Rectangle { visible: cityRow.kbdFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 14; radius: 1; color: theme.accent }

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8

                            UiIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                theme: view.theme
                                name: "shield"
                                color: theme.fgMuted
                                size: 16
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 70
                                text: cityRow.modelData.label
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontBody
                                font.weight: Font.Medium
                                elide: Text.ElideRight
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Connect"
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                            }
                        }

                        MouseArea {
                            id: cityMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !view.vpnBusy
                            cursorShape: Qt.PointingHandCursor
                            onClicked: view.connectTarget(cityRow.modelData.target)
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: view.citiesCountry !== view.selectedCountryTarget || view.filteredCities.length === 0
                        text: view.citiesCountry !== view.selectedCountryTarget
                            ? "Loading cities..."
                            : (view.citySearchQuery.trim() !== "" ? "No matching cities" : "No cities listed")
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                    }
                }

                UiScrollbar {
                    theme: view.theme
                    target: vpnCitiesList
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.topMargin: 6
                    anchors.bottomMargin: 6
                }
            }
        }

        // =====================================================================
        // SECTION 2: SPECIALTY GROUPS (P2P, Double VPN, Onion, Obfuscated...)
        // =====================================================================
        Rectangle {
            visible: view.activeSection === "groups"
            width: parent.width
            height: parent.height - 54 - 30 - 16 - (view.effectiveError !== "" ? 34 : 0)
            radius: 12
            color: theme.cardFill

            ListView {
                id: vpnGroupsList
                anchors.fill: parent
                anchors.margins: 6
                model: view.groups
                clip: true
                spacing: 3
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    id: grpRow
                    required property var modelData
                    required property int index
                    readonly property bool kbdFocused: view.keyNav && view.selectedIndex === index
                    width: ListView.view.width
                    height: 30
                    radius: 6
                    color: (kbdFocused || grpMouse.containsMouse) ? theme.softHover : theme.softClear
                    Rectangle { visible: grpRow.kbdFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 14; radius: 1; color: theme.accent }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: 8

                        UiIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            theme: view.theme
                            name: "shield"
                            color: theme.accent
                            size: 16
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 74
                            text: grpRow.modelData.label
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: Font.Medium
                            elide: Text.ElideRight
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Connect"
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                        }
                    }

                    MouseArea {
                        id: grpMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: !view.vpnBusy
                        cursorShape: Qt.PointingHandCursor
                        onClicked: view.connectTarget(grpRow.modelData.target)
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !view.groups || view.groups.length === 0
                    text: "Loading specialty groups..."
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontBody
                }
            }

            UiScrollbar {
                theme: view.theme
                target: vpnGroupsList
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: 6
                anchors.bottomMargin: 6
            }
        }

        // =====================================================================
        // SECTION 3: NORDVPN SETTINGS
        // =====================================================================
        Rectangle {
            visible: view.activeSection === "settings"
            width: parent.width
            height: parent.height - 54 - 30 - 16 - (view.effectiveError !== "" ? 34 : 0)
            radius: 12
            color: theme.cardFill

            Flickable {
                id: vpnSettingsFlick
                anchors.fill: parent
                anchors.margins: 8
                contentHeight: vpnSettingsCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: vpnSettingsCol
                    width: parent.width
                    spacing: 6

                    component SettingToggleRow: Rectangle {
                        id: stRow
                        property string title: ""
                        property string subtitle: ""
                        property bool checked: false
                        property bool kbdFocused: false
                        readonly property bool hovered: stRowMouse.containsMouse
                        signal toggled()

                        width: parent.width
                        height: 34
                        radius: 6
                        scale: stRowMouse.pressed ? 0.98 : 1.0
                        color: (kbdFocused || stRowMouse.containsMouse) ? theme.softHover : theme.softClear
                        Rectangle {
                            anchors.fill: parent
                            radius: 6
                            visible: stRowMouse.pressed
                            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                        }
                        Rectangle { visible: stRow.kbdFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 16; radius: 1; color: theme.accent }

                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 130 } }

                        MouseArea {
                            id: stRowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: view.settings && view.settings.available
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                            onClicked: stRow.toggled()
                        }

                        Column {
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.right: stSwitch.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0

                            Text {
                                text: stRow.title
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontBody
                                font.weight: Font.DemiBold
                            }

                            Text {
                                visible: stRow.subtitle !== ""
                                text: stRow.subtitle
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontMicro
                                elide: Text.ElideRight
                                width: parent.width
                            }
                        }

                        UiSwitch {
                            id: stSwitch
                            theme: view.theme
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            checked: stRow.checked
                            enabled: view.settings && view.settings.available
                        }
                    }

                    // Protocol selector (NordVPN 6.0.2: nordlynx, openvpn_udp, openvpn_tcp)
                    Item {
                        width: parent.width
                        height: 30

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Protocol"
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                            font.weight: Font.DemiBold
                        }

                        Rectangle {
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 174
                            height: 26
                            radius: 6
                            color: theme.softDeep
                            opacity: (view.settings && view.settings.available) ? 1.0 : 0.5

                            Row {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 3

                                Repeater {
                                    model: [
                                        { id: "nordlynx",    label: "Lynx", col: 0 },
                                        { id: "openvpn_udp", label: "UDP",  col: 1 },
                                        { id: "openvpn_tcp", label: "TCP",  col: 2 }
                                    ]
                                    delegate: Rectangle {
                                        id: techSeg
                                        required property var modelData
                                        readonly property string curProto: (view.settings.protocol || view.settings.technology || "").toLowerCase()
                                        readonly property bool selected: (modelData.id === "nordlynx" && curProto.indexOf("lynx") >= 0)
                                            || (modelData.id === "openvpn_udp" && curProto.indexOf("udp") >= 0)
                                            || (modelData.id === "openvpn_tcp" && curProto.indexOf("tcp") >= 0)
                                        readonly property bool kbdFocused: view.activeSection === "settings" && view.settingsFocusRow === 0 && view.settingsTechCol === modelData.col
                                        width: (parent.width - 6) / 3
                                        height: parent.height
                                        radius: 4
                                        color: selected ? theme.softCard
                                            : (kbdFocused || techMouse.containsMouse) ? theme.softHover
                                            : theme.softClear
                                        Rectangle { visible: techSeg.kbdFocused; x: 0; anchors.verticalCenter: parent.verticalCenter; width: 2; height: 12; radius: 1; color: theme.accent }

                                        Behavior on color { ColorAnimation { duration: 130 } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: techSeg.modelData.label
                                            color: techSeg.selected ? theme.accent : theme.fgMuted
                                            font.family: theme.uiFontFamily
                                            font.pixelSize: NotchMetrics.fontCaption
                                            font.weight: techSeg.selected ? Font.DemiBold : Font.Medium
                                        }

                                        MouseArea {
                                            id: techMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: view.settings && view.settings.available
                                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                            onClicked: view.requestSetSetting("protocol", techSeg.modelData.id)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    SettingToggleRow {
                        title: "Kill Switch"
                        subtitle: view.killSwitchArmed ? "Cuts traffic when VPN is off · press again"
                                                        : "Block traffic if VPN drops"
                        checked: !!view.settings.killSwitch
                        kbdFocused: view.activeSection === "settings" && view.settingsFocusRow === 1
                        onToggled: view.toggleKillSwitch(true)
                        // The pointer leaving the row cancels an armed enable.
                        onHoveredChanged: if (!hovered) killArm.pointerLeft("killswitch")
                    }

                    SettingToggleRow {
                        title: "Auto-connect"
                        subtitle: "Connect automatically on startup"
                        checked: !!view.settings.autoConnect
                        kbdFocused: view.activeSection === "settings" && view.settingsFocusRow === 2
                        onToggled: view.requestSetSetting("autoconnect", checked ? "off" : "on")
                    }

                    SettingToggleRow {
                        title: "LAN Discovery"
                        subtitle: "Allow local network devices"
                        checked: !!view.settings.lanDiscovery
                        kbdFocused: view.activeSection === "settings" && view.settingsFocusRow === 3
                        onToggled: view.requestSetSetting("lan-discovery", checked ? "off" : "on")
                    }

                    SettingToggleRow {
                        title: "Real-time protection"
                        subtitle: "Block scams, phishing, and ads"
                        checked: !!view.settings.threatProtectionLite
                        kbdFocused: view.activeSection === "settings" && view.settingsFocusRow === 4
                        onToggled: view.requestSetSetting("protection", checked ? "off" : "on")
                    }

                    // Account + GUI fallback row for advanced options (Meshnet, Post-quantum, Allowlist, DNS)
                    Row {
                        width: parent.width
                        spacing: 6

                        UiButton {
                            theme: view.theme
                            text: "Open app"
                            icon: "open_in_new"
                            dense: true
                            onClicked: {
                                if (!RuntimeMode.preview) Quickshell.execDetached(["nordvpn-gui"]);
                            }
                        }

                        UiButton {
                            theme: view.theme
                            text: "Services"
                            icon: "swap_horiz"
                            dense: true
                            onClicked: view.activeService = ""
                        }

                        UiButton {
                            theme: view.theme
                            visible: view.account && view.account.loggedIn
                            text: "Log out"
                            icon: "logout"
                            danger: true
                            dense: true
                            onClicked: view.requestLogout()
                        }
                    }
                }
            }
        }
    }
}
