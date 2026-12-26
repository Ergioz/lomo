// Bento Soft-Fill Battery / Control Center / Monitor / Power Panel for the notch.
//
// Three purpose-built views with H3 (Ghost + Gradient Dot) header navigation
// and data-driven dynamic sizing:
//   0. Control Center — Stacked Wi-Fi / Bluetooth / NordVPN pills with in-panel
//      drill-down sub-views (Wi-Fi networks + PSK, Bluetooth devices, PipeWire
//      audio outputs), 3-state Power Profile bar, and sliders (Volume,
//      Microphone, Brightness).
//   1. Monitor — Live on-demand hardware telemetry from `lomo-ctl` (CPU & GPU
//      ring gauges with real temperatures, RAM & DISK linear bars), live
//      systemd service pills, and the SNI System Tray (hidden when empty).
//   2. Power — Compact 2x3 keyboard-first session/system power grid with
//      accent-border focus (1.5px) + 0.98 press scale and 750ms hold-to-confirm on destructive
//      actions (instant Lock).
import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: panel

    required property var theme
    property bool isOpen: false
    property bool hasBattery: false
    property int batteryPercent: 0
    property bool charging: false
    property var battery: null
    property var audioSink: null
    property var audioSinks: []
    property var audioSource: null
    property var audioSources: []
    property real audioVolume: 0
    property bool audioMuted: false
    property var setAudioVolume: v => {}
    property var toggleAudioMute: () => {}
    property var setDefaultAudioSink: node => {}
    property var setDefaultAudioSource: node => {}
    property real micVolume: 0
    property bool micMuted: false
    property var setMicVolume: v => {}
    property var toggleMicMute: () => {}
    // fn(line): write one NDJSON command to the daemon socket.
    property var sendCommand: null
    // fn(item, iconItem): open the platform menu for a tray item.
    property var openTrayMenu: (item, iconItem) => {}
    property var windows: []

    signal lockRequested()
    signal closeRequested()
    signal focusRestoreRequested()

    readonly property int tabControl: 0
    readonly property int tabMonitor: 1
    readonly property int tabPower: 2
    readonly property var tabIcons: ["sliders", "activity", "power"]
    readonly property var tabLabels: ["Control Center", "Monitor", "Power"]
    property int tabIndex: tabControl
    property bool hintsExpanded: false
    property int viewSlideDir: 1

    // Control Center drill-down sub-view: "" | "wifi" | "bluetooth" | "vpn" | "audio" | "mic"
    property string subView: ""
    property var wifiProfile: null
    property bool wifiBusy: false

    // Monitor drill-down sub-view: "" | "cpu" | "gpu" | "ram" | "disk" | "network" | "services" | "tray"
    property string monitorSubView: ""
    readonly property bool inSubView: (tabIndex === tabControl && subView !== "")
        || (tabIndex === tabMonitor && monitorSubView !== "")
    property bool monitorDetailLoading: false
    property bool monitorGrouped: true
    property string monitorDiskPath: "~"
    property var monitorDetail: ({ metric: "", path: "~", totalLabel: "", scanning: false, items: [], files: [] })
    property var networkDetail: ({
        iface: "", downLabel: "0 B/s", upLabel: "0 B/s", downBps: 0, upBps: 0,
        rxTotalLabel: "0 B", txTotalLabel: "0 B",
        ssid: "", dbm: null, signalPct: null, band: "", channel: "", linkRate: "",
        localIp: "", gateway: "", pingMs: null, interfaces: [], connections: []
    })
    property var servicesDetail: ({ totalMemLabel: "0 MB", activeCount: 0, services: [] })
    property var cpuHistory: [0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1, 0.1]
    property var gpuHistory: [0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05]
    property var netHistory: [0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05]

    // Daemon-backed state (brightness, NordVPN, live system telemetry).
    property real brightnessValue: 0
    property bool brightnessAvailable: false
    property bool vpnAvailable: true
    property bool vpnConnected: false
    property string vpnStatus: ""
    property string vpnLocation: ""
    property string vpnServer: ""
    property string vpnIp: ""
    property string vpnTechnology: ""
    property bool vpnBusy: false
    property var vpnCountries: []
    property var vpnCities: []
    property string vpnCitiesCountry: ""
    property var vpnGroups: []
    property var vpnSettings: ({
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
    property var vpnAccount: ({
        available: false,
        loggedIn: false,
        email: "",
        service: "",
        loginUrl: "",
        message: "",
        error: ""
    })
    property string vpnError: ""

    property var sysStats: ({
        cpu: { percent: 0, freqGhz: null, cores: 0, load1: 0, tempC: null },
        gpu: { available: false, name: "", percent: null, freqGhz: null, tempC: null },
        ram: { usedGb: 0, totalGb: 0, swapUsedGb: 0, percent: 0 },
        disk: { usedGb: 0, totalGb: 0, percent: 0 },
        net: { iface: "", downBps: 0, upBps: 0, downLabel: "0 B/s", upLabel: "0 B/s", rxTotalLabel: "0 B", txTotalLabel: "0 B", dbm: null },
        services: [
            { name: "lomo-ctl", active: false },
            { name: "NetworkMgr", active: false },
            { name: "pipewire", active: false },
            { name: "docker", active: false }
        ]
    })

    // --- Live Networking & Bluetooth models ---
    readonly property var wifiDevice: {
        if (RuntimeMode.preview) return null;
        const devs = Networking.devices.values;
        for (let i = 0; i < devs.length; i++) {
            if (devs[i].type === DeviceType.Wifi) return devs[i];
        }
        return null;
    }

    readonly property var activeWifiNetwork: {
        if (!wifiDevice) return null;
        const nets = wifiDevice.networks.values;
        for (let i = 0; i < nets.length; i++) {
            if (nets[i].connected) return nets[i];
        }
        return null;
    }

    readonly property var sortedWifiNetworks: {
        if (!wifiDevice || !Networking.wifiEnabled) return [];
        const raw = wifiDevice.networks.values;
        const seen = {};
        const list = [];
        for (let i = 0; i < raw.length; i++) {
            const n = raw[i];
            if (!n.name) continue;
            if (!seen[n.name] || n.connected || n.signalStrength > seen[n.name].signalStrength) {
                seen[n.name] = n;
            }
        }
        for (const key in seen) list.push(seen[key]);
        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.known !== b.known) return a.known ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });
        return list;
    }

    readonly property var btAdapter: RuntimeMode.preview ? null : Bluetooth.defaultAdapter

    readonly property var connectedBtDevices: {
        const devs = Bluetooth.devices.values;
        const list = [];
        for (let i = 0; i < devs.length; i++) {
            if (devs[i].connected) list.push(devs[i]);
        }
        return list;
    }

    readonly property var sortedBtDevices: {
        if (!btAdapter || !btAdapter.enabled) return [];
        const raw = Bluetooth.devices.values;
        const list = [];
        for (let i = 0; i < raw.length; i++) {
            const d = raw[i];
            if (d.connected || d.paired || (d.name && d.name !== d.address)) {
                list.push(d);
            }
        }
        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1;
            if (a.paired !== b.paired) return a.paired ? -1 : 1;
            return (a.name || a.address).localeCompare(b.name || b.address);
        });
        return list;
    }

    readonly property bool hasTrayItems: SystemTray.items.values.length > 0

    // --- Battery subtitle (shows % inside the menu since the top strip is icon-only) ---
    readonly property string batterySubtitle: {
        if (!hasBattery || !battery) return "Quick Controls";
        let stateLabel = "On Battery";
        if (battery.state === UPowerDeviceState.Charging) stateLabel = "Charging";
        else if (battery.state === UPowerDeviceState.FullyCharged) stateLabel = "Full";
        else if (battery.state === UPowerDeviceState.PendingCharge) stateLabel = "Plugged In";

        const parts = [batteryPercent + "%", stateLabel];
        if (battery.state === UPowerDeviceState.Charging && battery.timeToFull > 0) {
            parts.push(NotchFormat.duration(battery.timeToFull) + " to full");
        } else if (battery.state === UPowerDeviceState.Discharging && battery.timeToEmpty > 0) {
            parts.push(NotchFormat.duration(battery.timeToEmpty) + " left");
        }
        if (battery.changeRate && battery.changeRate > 0.05) {
            parts.push(battery.changeRate.toFixed(1) + " W");
        }
        return parts.join(" · ");
    }

    readonly property string headerTitle: {
        if (tabIndex === tabControl) {
            if (subView === "wifi") return "Wi-Fi";
            if (subView === "bluetooth") return "Bluetooth";
            if (subView === "vpn") return "VPN";
            if (subView === "audio") return "Audio Output";
            if (subView === "mic") return "Microphone Input";
            return "Control Center";
        }
        if (tabIndex === tabMonitor) {
            if (monitorSubView === "cpu") return "CPU";
            if (monitorSubView === "gpu") return "GPU";
            if (monitorSubView === "ram") return "RAM";
            if (monitorSubView === "disk") return "Disk";
            if (monitorSubView === "network") return "Network & Wi-Fi";
            if (monitorSubView === "services") return "Services";
            if (monitorSubView === "tray") {
                if (traySubView && traySubView.menuTargetItem !== null) {
                    return traySubView.displayName(traySubView.menuTargetItem);
                }
                return "System Tray";
            }
            return "Monitor";
        }
        return "Power";
    }

    readonly property string headerSubtitle: {
        if (tabIndex === tabControl) {
            if (subView === "wifi") return activeWifiNetwork ? activeWifiNetwork.name : "Available Networks";
            if (subView === "bluetooth") return connectedBtDevices.length > 0
                ? (connectedBtDevices[0].name || "Connected") : "Paired & Nearby";
            if (subView === "vpn") {
                if (vpnConnected) return "NordVPN · " + (vpnLocation || "Connected");
                if (!vpnSubView || vpnSubView.activeService === "") return "Select Service";
                if (vpnAccount && vpnAccount.available && !vpnAccount.loggedIn) return "NordVPN · Sign in";
                const sec = vpnSubView.activeSection;
                return "NordVPN · " + (sec === "groups" ? "Groups" : (sec === "settings" ? "Settings" : "Locations"));
            }
            if (subView === "audio") return "PipeWire Output Devices";
            if (subView === "mic") return "PipeWire Input Devices";
            return batterySubtitle;
        }
        if (tabIndex === tabMonitor) {
            if (monitorSubView === "cpu") return "Top CPU Processes · Live";
            if (monitorSubView === "gpu") return "Active GPU Clients · Live";
            if (monitorSubView === "ram") return "Top Memory Processes · Live";
            if (monitorSubView === "disk") return "Top Home Folders";
            if (monitorSubView === "network") return (networkDetail.iface || "Network")
                + (networkDetail.ssid ? (" · " + networkDetail.ssid) : "");
            if (monitorSubView === "services") return "Systemd Units · User & System";
            if (monitorSubView === "tray") {
                if (traySubView && traySubView.menuTargetItem !== null) {
                    const stack = traySubView.menuStack || [];
                    if (stack.length > 0) return traySubView.cleanLabel(stack[stack.length - 1].text);
                    return "System Tray · Menu";
                }
                return "Background Apps · Restore or Quit";
            }
            return "Hardware & Services · Live";
        }
        return "Session & System · Hold to confirm";
    }

    // --- Data-driven dynamic sizing (no implicitHeight feedback loops) ---
    readonly property int subViewItemCount: {
        if (subView === "audio") return audioSinks.length;
        if (subView === "mic") return audioSources.length;
        return 0;
    }

    // Sub-view handles for the UI kit gallery (drives nested states such as the
    // VPN sections or an expanded service); not used by the shell itself.
    readonly property var vpnView: vpnLoader.item
    readonly property var servicesView: svcLoader.item
    readonly property var wifiSubView: wifiLoader.item
    readonly property var btSubView: btLoader.item
    readonly property var vpnSubView: vpnLoader.item
    readonly property var procSubView: procLoader.item
    readonly property var diskSubView: diskLoader.item
    readonly property var netSubView: netLoader.item
    readonly property var svcSubView: svcLoader.item
    readonly property var traySubView: trayLoader.item

    // 392 plus the 44 the rail takes with its spacing, for the whole panel so it does not change width between its pages.
    readonly property real preferredWidth: 436

    // The three main pages are one page card with the rail (UI database entry `surfaces`); sub-views keep the old header until they move.
    readonly property bool pageCard: !(tabIndex === tabControl && subView !== "") && !(tabIndex === tabMonitor && monitorSubView !== "")
    readonly property real pageBodyHeight: {
        if (tabIndex === tabControl) return 94 + 6 + (brightnessAvailable ? 118 : 82) + 6 + 48;
        // 74 (CPU/GPU) + 6 + 58 (RAM/DISK) + 6 + 54 (Net & Power) + 6 + 56 (Services) + optional 48 (6 + 42 Tray)
        if (tabIndex === tabMonitor) return 74 + 6 + 58 + 6 + 54 + 6 + 56 + (hasTrayItems ? 48 : 0);
        // Power: 2x3 action grid (3 rows x 64 + 2 x 6 gaps)
        return 204;
    }
    readonly property real pageCardHeight: 6 + NotchMetrics.panelHeaderHeight + pageBodyHeight + 6

    readonly property real preferredHeight: {
        if (pageCard) return 66 + pageCardHeight + 10 + hintHeight;
        // Vertical chrome in Island.qml: topMargin (44) + bottomMargin (22) = 66.
        const chrome = 66;
        const headerBlock = NotchMetrics.panelHeaderHeight + 10; // header + spacing
        const hint = hintHeight; // footer rows come from the current page (hintRows)
        if (tabIndex === tabControl) {
            if (subView === "wifi") {
                const bodyH = wifiSubView ? wifiSubView.preferredBodyHeight : 300;
                return chrome + headerBlock + bodyH + 8 + hint;
            }
            if (subView === "bluetooth") {
                const bodyH = btSubView ? btSubView.preferredBodyHeight : 300;
                return chrome + headerBlock + bodyH + 8 + hint;
            }
            if (subView === "vpn") {
                const bodyH = vpnSubView ? vpnSubView.preferredBodyHeight : 112;
                return chrome + headerBlock + bodyH + 8 + hint;
            }
            if (subView !== "") {
                const rows = Math.min(Math.max(subViewItemCount, 1), 5);
                // Matches NotchControlAudioList.listHeight (30px row + 4px gap + 6px top/bottom inset).
                const listH = rows * 34 + 8;
                return chrome + headerBlock + listH + 8 + hint;
            }
        }
        if (tabIndex === tabMonitor) {
            if (monitorSubView === "tray") {
                return chrome + headerBlock + trayBodyHeight + 8 + hint;
            }
            if (monitorSubView !== "") {
                return chrome + headerBlock + 300 + 8 + hint;
            }
        }
        // The three main pages returned above.
        return 0;
    }

    // System Tray body: both the app list and the DBusMenu card size tightly to
    // their rows (capped so long menus scroll cleanly without empty whitespace).
    readonly property real trayBodyHeight: {
        if (traySubView && traySubView.menuTargetItem !== null) {
            return Math.min(Math.max(traySubView.menuContentHeight, 30), 288) + 12;
        }
        const trayRows = Math.min(Math.max(SystemTray.items.values.length, 1), 5);
        return 22 + 8 + (trayRows * 50 + 8);
    }

    // --- Shortcut footer: rows come from the page and its state ---
    // Sub-views publish `hintRows` (only the shortcuts active in their current
    // state); the three tab roots do the same. The footer height is derived
    // from the same rows, like Media and Theme.
    readonly property string hintPage: {
        if (tabIndex === tabControl) return subView !== "" ? subView : "control";
        if (tabIndex === tabMonitor) return monitorSubView !== "" ? monitorSubView : "monitor";
        return "power";
    }
    readonly property var fallbackHintRows: [[{ key: "Esc", label: "Back" }]]

    function hintsFor(page) {
        let view = null;
        if (page === "control") view = controlTab;
        else if (page === "monitor") view = monitorTab;
        else if (page === "power") view = powerTab;
        else if (page === "wifi") view = wifiLoader.item;
        else if (page === "bluetooth") view = btLoader.item;
        else if (page === "vpn") view = vpnLoader.item;
        else if (page === "audio") view = audioSubView;
        else if (page === "mic") view = micSubView;
        else if (page === "cpu" || page === "gpu" || page === "ram") view = procLoader.item;
        else if (page === "disk") view = diskLoader.item;
        else if (page === "network") view = netLoader.item;
        else if (page === "services") view = svcLoader.item;
        else if (page === "tray") view = trayLoader.item;
        return view && view.hintRows ? view.hintRows : fallbackHintRows;
    }

    readonly property var hintRows: hintsFor(hintPage)
    readonly property real hintHeight: NotchFormat.hintFooterHeight(hintRows.length, hintsExpanded)

    // --- Power tab state (2x3 Bento Grid, 750ms hold-to-confirm) ---
    readonly property var powerActions: [
        // Restarts the shell and the daemon: accent-styled like Lock, but held like the system actions.
        { id: "reload",   label: "ReLomo",      icon: "refresh", key: "U", danger: false, instant: true, hold: true },
        { id: "lock",     label: "Lock",        icon: "lock",    key: "L", danger: false, instant: true },
        { id: "suspend",  label: "Suspend",     icon: "suspend", key: "S", danger: false, instant: false },
        { id: "logout",   label: "Logout",      icon: "logout",  key: "E", danger: false, instant: false },
        { id: "reboot",   label: "Reboot",      icon: "reboot",  key: "R", danger: true,  instant: false },
        { id: "shutdown", label: "Shutdown",    icon: "power",   key: "P", danger: true,  instant: false }
    ]
    // :focus-visible rule (entry `interaction-states`): no keyboard focus bar on open.
    property int powerFocusIndex: -1
    property int controlFocusIndex: -1
    property int powerProfileFocusCol: 1
    property int monitorFocusIndex: -1
    property int audioFocusIndex: 0
    property int holdingIndex: -1
    property real holdProgress: 0

    readonly property string activeProfileLabel: {
        if (PowerProfiles.profile === PowerProfile.PowerSaver) return "Power Saver";
        if (PowerProfiles.profile === PowerProfile.Performance) return "Performance";
        return "Balanced";
    }

    function powerProfileList() {
        return PowerProfiles.hasPerformanceProfile
            ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
            : [PowerProfile.PowerSaver, PowerProfile.Balanced];
    }

    function syncPowerProfileFocus() {
        const opts = powerProfileList();
        const idx = opts.indexOf(PowerProfiles.profile);
        powerProfileFocusCol = idx >= 0 ? idx : 0;
    }

    NumberAnimation {
        id: holdAnim
        target: panel
        property: "holdProgress"
        from: 0
        to: 1
        duration: 750
        easing.type: Easing.Linear
        onFinished: {
            if (panel.holdingIndex >= 0 && panel.holdProgress >= 0.999) {
                const idx = panel.holdingIndex;
                panel.holdingIndex = -1;
                panel.holdProgress = 0;
                panel.executePowerAction(idx);
            }
        }
    }

    function startHold(idx, fromPointer) {
        if (idx < 0 || idx >= powerActions.length) return;
        if (!fromPointer) powerFocusIndex = idx;
        else powerFocusIndex = -1;
        if (powerActions[idx].instant && !powerActions[idx].hold) {
            executePowerAction(idx);
            return;
        }
        holdAnim.stop();
        holdingIndex = idx;
        holdProgress = 0;
        holdAnim.restart();
    }

    function cancelHold() {
        holdAnim.stop();
        holdingIndex = -1;
        holdProgress = 0;
    }

    function executePowerAction(idx) {
        const act = powerActions[idx];
        if (!act) return;
        // The UI kit gallery runs this panel too: its Power tab must never suspend, reboot,
        // power off or log out the machine it is shown on.
        if (RuntimeMode.preview) {
            panel.closeRequested();
            return;
        }
        if (act.id === "lock") {
            panel.lockRequested();
            return;
        }
        panel.closeRequested();
        if (act.id === "suspend") {
            Quickshell.execDetached(["systemctl", "suspend"]);
        } else if (act.id === "logout") {
            Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
        } else if (act.id === "reboot") {
            Quickshell.execDetached(["systemctl", "reboot"]);
        } else if (act.id === "shutdown") {
            Quickshell.execDetached(["systemctl", "poweroff"]);
        } else if (act.id === "reload") {
            Quickshell.execDetached(["systemctl", "--user", "restart", "lomo-ctl-daemon", "lomo-shell"]);
        }
    }

    // --- On-demand Monitor polling (active ONLY while Monitor tab is open) ---
    Timer {
        id: monitorPollTimer
        interval: 2000
        repeat: true
        running: panel.isOpen && panel.tabIndex === panel.tabMonitor
        onTriggered: {
            panel.requestSystemStats();
            if (panel.monitorSubView === "network") {
                panel.requestNetworkDetail(false);
            } else if (panel.monitorSubView === "services") {
                panel.requestServicesDetail();
            } else if (panel.monitorSubView !== "" && panel.monitorSubView !== "disk" && panel.monitorSubView !== "tray") {
                panel.requestMonitorDetail(panel.monitorSubView, false);
            }
        }
    }

    // Short retry timer while background DiskIndex finishes its initial/refresh scan.
    Timer {
        id: diskScanPollTimer
        interval: 550
        repeat: false
        onTriggered: {
            if (panel.isOpen && panel.tabIndex === panel.tabMonitor && panel.monitorSubView === "disk") {
                panel.requestMonitorDetail("disk", false);
            }
        }
    }

    function requestSystemStats() {
        if (sendCommand) {
            sendCommand(JSON.stringify({ type: "systemStats" }) + "\n");
        }
    }

    function requestMonitorDetail(metric, forceRefresh) {
        if (!metric || !sendCommand) return;
        const cmd = {
            type: "monitorDetail",
            metric: metric,
            grouped: monitorGrouped
        };
        if (metric === "disk") {
            cmd.path = monitorDiskPath || "~";
            if (forceRefresh) cmd.forceRefresh = true;
        }
        sendCommand(JSON.stringify(cmd) + "\n");
    }

    function killMonitorProcess(pid) {
        if (!pid || pid <= 1 || !sendCommand) return;
        sendCommand(JSON.stringify({ type: "killProcess", pid: pid }) + "\n");
        // Refresh process list shortly after SIGTERM.
        killRefreshTimer.restart();
    }

    Timer {
        id: killRefreshTimer
        interval: 350
        repeat: false
        onTriggered: {
            if (panel.isOpen && panel.tabIndex === panel.tabMonitor && panel.monitorSubView !== "") {
                panel.requestMonitorDetail(panel.monitorSubView, false);
            }
        }
    }

    function requestNetworkDetail(runPing) {
        if (!sendCommand) return;
        sendCommand(JSON.stringify({ type: "networkDetail", ping: !!runPing }) + "\n");
    }

    function requestServicesDetail() {
        if (!sendCommand) return;
        sendCommand(JSON.stringify({ type: "servicesDetail" }) + "\n");
    }

    function runServiceAction(unit, scope, action) {
        if (!sendCommand || !unit || !action) return;
        monitorDetailLoading = true;
        sendCommand(JSON.stringify({
            type: "serviceAction",
            unit: unit,
            scope: scope || "system",
            action: action
        }) + "\n");
    }

    function openMonitorSubView(metric) {
        viewSlideDir = 1;
        monitorSubView = metric;
        monitorDetailLoading = true;
        if (metric === "network") {
            requestNetworkDetail(true);
            return;
        }
        if (metric === "services") {
            requestServicesDetail();
            return;
        }
        if (metric === "tray") {
            monitorDetailLoading = false;
            if (traySubView) traySubView.resetState();
            return;
        }
        if (metric === "disk") monitorDiskPath = "~";
        monitorDetail = { metric: metric, path: monitorDiskPath, totalLabel: "", scanning: metric === "disk", items: [], files: [] };
        requestMonitorDetail(metric, false);
    }

    function closeMonitorSubView() {
        if (monitorSubView !== "") viewSlideDir = -1;
        monitorSubView = "";
        monitorDetailLoading = false;
        diskScanPollTimer.stop();
        if (traySubView) traySubView.resetState();
        focusRestoreRequested();
    }

    // Pointer modality (:focus-visible): moving the pointer (>1px) hides the keyboard focus bar.
    property point lastPointerPos: Qt.point(-1, -1)
    HoverHandler {
        onPointChanged: {
            const p = point.position;
            if (panel.lastPointerPos.x >= 0 && (Math.abs(p.x - panel.lastPointerPos.x) > 1 || Math.abs(p.y - panel.lastPointerPos.y) > 1)) {
                if (panel.controlFocusIndex >= 0) panel.controlFocusIndex = -1;
                if (panel.monitorFocusIndex >= 0) panel.monitorFocusIndex = -1;
                if (panel.powerFocusIndex >= 0) panel.powerFocusIndex = -1;
            }
            panel.lastPointerPos = p;
        }
    }

    // --- Public API called by Island.qml and shell.qml ---
    function openTab(i) {
        const idx = (i >= 0 && i < tabIcons.length) ? i : tabControl;
        if (idx !== tabIndex) {
            viewSlideDir = idx > tabIndex ? 1 : -1;
        }
        closeSubView();
        closeMonitorSubView();
        cancelHold();
        controlFocusIndex = -1;
        syncPowerProfileFocus();
        monitorFocusIndex = -1;
        tabIndex = idx;
        if (idx === tabControl && sendCommand) {
            sendCommand(JSON.stringify({ type: "brightnessGet" }) + "\n");
            vpnBusy = true;
            sendCommand(JSON.stringify({ type: "vpnStatus" }) + "\n");
        } else if (idx === tabMonitor) {
            requestSystemStats();
        } else if (idx === tabPower) {
            powerFocusIndex = -1;
        }
        focusRestoreRequested();
    }

    function selectTab(i) {
        if (i < 0 || i >= tabIcons.length) return;
        openTab(i);
    }

    function cycleTab(dir) {
        openTab((tabIndex + dir + tabIcons.length) % tabIcons.length);
    }

    function openSubView(name) {
        viewSlideDir = 1;
        subView = name;
        if (name === "wifi") {
            if (wifiSubView) wifiSubView.resetState();
            if (wifiDevice && Networking.wifiEnabled) wifiDevice.scannerEnabled = true;
        } else if (name === "bluetooth") {
            if (btSubView) btSubView.resetState();
            if (btAdapter && btAdapter.enabled) btAdapter.discovering = true;
        } else if (name === "vpn") {
            vpnError = "";
            if (vpnSubView) vpnSubView.resetState();
            if (sendCommand) {
                sendCommand(JSON.stringify({ type: "vpnAccount" }) + "\n");
                if (vpnCountries.length === 0) sendCommand(JSON.stringify({ type: "vpnCountries" }) + "\n");
                if (vpnGroups.length === 0) sendCommand(JSON.stringify({ type: "vpnGroups" }) + "\n");
                sendCommand(JSON.stringify({ type: "vpnSettings" }) + "\n");
            }
        } else if (name === "audio") {
            let idx = 0;
            if (audioSink) {
                for (let i = 0; i < audioSinks.length; i++) {
                    if (audioSinks[i].id === audioSink.id) {
                        idx = i;
                        break;
                    }
                }
            }
            audioFocusIndex = idx;
            if (audioSinks.length > 0) audioSubView.listView.positionViewAtIndex(idx, ListView.Contain);
        } else if (name === "mic") {
            let idx = 0;
            if (audioSource) {
                for (let i = 0; i < audioSources.length; i++) {
                    if (audioSources[i].id === audioSource.id) {
                        idx = i;
                        break;
                    }
                }
            }
            audioFocusIndex = idx;
            if (audioSources.length > 0) micSubView.listView.positionViewAtIndex(idx, ListView.Contain);
        }
    }

    function closeSubView() {
        if (subView !== "") viewSlideDir = -1;
        if (wifiSubView) wifiSubView.resetState();
        if (btSubView) btSubView.resetState();
        if (vpnSubView) vpnSubView.resetState();
        audioFocusIndex = 0;
        if (wifiDevice && wifiDevice.scannerEnabled) wifiDevice.scannerEnabled = false;
        if (btAdapter && btAdapter.discovering) btAdapter.discovering = false;
        subView = "";
        focusRestoreRequested();
    }

    function onClosed() {
        closeSubView();
        closeMonitorSubView();
        cancelHold();
        controlFocusIndex = -1;
        monitorFocusIndex = -1;
        powerFocusIndex = -1;
        hintsExpanded = false;
    }

    // Monitor sub-view that is currently shown (null on the overview).
    function monitorView() {
        if (monitorSubView === "cpu" || monitorSubView === "gpu" || monitorSubView === "ram") return procSubView;
        if (monitorSubView === "disk") return diskSubView;
        if (monitorSubView === "network") return netSubView;
        if (monitorSubView === "services") return svcSubView;
        if (monitorSubView === "tray") return traySubView;
        return null;
    }

    // Returns true if Escape was consumed internally (exiting sub-forms,
    // cancelling an armed action or leaving a sub-view).
    function handleEscape() {
        if (tabIndex === tabControl) {
            if (subView === "wifi" && wifiSubView && wifiSubView.handleEscape()) return true;
            if (subView === "bluetooth" && btSubView && btSubView.handleEscape()) return true;
            if (subView === "vpn" && vpnSubView && vpnSubView.handleEscape()) return true;
            if (subView !== "") {
                closeSubView();
                return true;
            }
        }
        if (tabIndex === tabMonitor && monitorSubView !== "") {
            const mv = monitorView();
            if (mv && mv.handleEscape && mv.handleEscape()) return true;
            closeMonitorSubView();
            return true;
        }
        return false;
    }

    function powerKeyToIndex(key) {
        if (key === Qt.Key_U) return 0;
        if (key === Qt.Key_L) return 1;
        if (key === Qt.Key_S) return 2;
        if (key === Qt.Key_E) return 3;
        if (key === Qt.Key_R) return 4;
        if (key === Qt.Key_P) return 5;
        return -1;
    }

    function handleKeyPressed(event) {
        if ((event.key === Qt.Key_Question || event.text === "?") && !event.isAutoRepeat) {
            hintsExpanded = !hintsExpanded;
            return true;
        }
        // Only focus movement and slider steps repeat while a key is held:
        // every other key (toggles, Enter/Space, K, S, R...) acts once.
        if (event.isAutoRepeat && !NotchFormat.isNavKey(event.key)) return true;
        // --- Active sub-view keyboard delegation ---
        if (tabIndex === tabControl && subView !== "") {
            if (subView === "wifi") return wifiSubView ? wifiSubView.handleKeyPressed(event) : false;
            if (subView === "bluetooth") return btSubView ? btSubView.handleKeyPressed(event) : false;
            if (subView === "vpn") return vpnSubView ? vpnSubView.handleKeyPressed(event) : false;
            if (subView === "audio" || subView === "mic") {
                const items = subView === "audio" ? audioSinks : audioSources;
                const listView = subView === "audio" ? audioSubView.listView : micSubView.listView;
                const k = event.key;
                if (k === Qt.Key_Down || k === Qt.Key_Up) {
                    if (items.length === 0) return true;
                    if (audioFocusIndex < 0 || audioFocusIndex >= items.length) {
                        audioFocusIndex = 0;
                    } else if (k === Qt.Key_Down) {
                        audioFocusIndex = (audioFocusIndex + 1) % items.length;
                    } else {
                        audioFocusIndex = (audioFocusIndex - 1 + items.length) % items.length;
                    }
                    listView.positionViewAtIndex(audioFocusIndex, ListView.Contain);
                    return true;
                }
                if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
                    if (audioFocusIndex >= 0 && audioFocusIndex < items.length) {
                        if (subView === "audio") setDefaultAudioSink(items[audioFocusIndex]);
                        else setDefaultAudioSource(items[audioFocusIndex]);
                    }
                    return true;
                }
                return false;
            }
            return false;
        }
        if (tabIndex === tabMonitor && monitorSubView !== "") {
            if (monitorSubView === "cpu" || monitorSubView === "gpu" || monitorSubView === "ram") {
                return procSubView ? procSubView.handleKeyPressed(event) : false;
            }
            if (monitorSubView === "disk") return diskSubView ? diskSubView.handleKeyPressed(event) : false;
            if (monitorSubView === "network") return netSubView ? netSubView.handleKeyPressed(event) : false;
            if (monitorSubView === "services") return svcSubView ? svcSubView.handleKeyPressed(event) : false;
            if (monitorSubView === "tray") return traySubView ? traySubView.handleKeyPressed(event) : false;
            return false;
        }

        // --- Tab 0: Control Center keyboard navigation ---
        if (tabIndex === tabControl && subView === "") {
            const k = event.key;
            if (k === Qt.Key_Down || k === Qt.Key_Up || k === Qt.Key_Left || k === Qt.Key_Right) {
                if (controlFocusIndex < 0) {
                    controlFocusIndex = 0;
                    return true;
                }
                if (controlFocusIndex === 0 && (k === Qt.Key_Right || k === Qt.Key_Left)) { controlFocusIndex = 1; return true; }
                if (controlFocusIndex === 1 && (k === Qt.Key_Left || k === Qt.Key_Right)) { controlFocusIndex = 0; return true; }
                if (controlFocusIndex === 3 && (k === Qt.Key_Left || k === Qt.Key_Right)) {
                    setAudioVolume(audioVolume + (k === Qt.Key_Right ? 0.05 : -0.05));
                    return true;
                }
                if (controlFocusIndex === 4 && (k === Qt.Key_Left || k === Qt.Key_Right)) {
                    setMicVolume(micVolume + (k === Qt.Key_Right ? 0.05 : -0.05));
                    return true;
                }
                if (controlFocusIndex === 5 && (k === Qt.Key_Left || k === Qt.Key_Right)) {
                    setBrightness(brightnessValue + (k === Qt.Key_Right ? 0.05 : -0.05));
                    return true;
                }
                if (controlFocusIndex === 6 && (k === Qt.Key_Left || k === Qt.Key_Right)) {
                    const count = powerProfileList().length;
                    const dir = k === Qt.Key_Right ? 1 : -1;
                    powerProfileFocusCol = (powerProfileFocusCol + dir + count) % count;
                    return true;
                }
                if (k === Qt.Key_Down) {
                    if (controlFocusIndex === 0 || controlFocusIndex === 1) controlFocusIndex = 2;
                    else if (controlFocusIndex === 4 && !brightnessAvailable) controlFocusIndex = 6;
                    else controlFocusIndex = (controlFocusIndex + 1) % 7;
                    if (controlFocusIndex === 6) syncPowerProfileFocus();
                    return true;
                }
                if (k === Qt.Key_Up) {
                    if (controlFocusIndex === 2) controlFocusIndex = 0;
                    else if (controlFocusIndex === 6 && !brightnessAvailable) controlFocusIndex = 4;
                    else if (controlFocusIndex === 0 || controlFocusIndex === 1) controlFocusIndex = 6;
                    else controlFocusIndex = controlFocusIndex - 1;
                    if (controlFocusIndex === 6) syncPowerProfileFocus();
                    return true;
                }
                return true;
            }
            if (controlFocusIndex >= 0 && (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)) {
                const isEnter = (k === Qt.Key_Return || k === Qt.Key_Enter);
                if (controlFocusIndex === 0) {
                    if (isEnter && wifiDevice) openSubView("wifi");
                    else if (wifiDevice) RuntimeMode.toggleWifi();
                } else if (controlFocusIndex === 1) {
                    if (isEnter && btAdapter) openSubView("bluetooth");
                    else if (btAdapter) btAdapter.enabled = !btAdapter.enabled;
                } else if (controlFocusIndex === 2) {
                    if (isEnter && vpnAvailable) openSubView("vpn");
                    else toggleVpn();
                } else if (controlFocusIndex === 3) {
                    if (isEnter && audioSinks.length > 0) openSubView("audio");
                    else toggleAudioMute();
                } else if (controlFocusIndex === 4) {
                    if (isEnter && audioSources.length > 0) openSubView("mic");
                    else toggleMicMute();
                } else if (controlFocusIndex === 6) {
                    const opts = powerProfileList();
                    if (powerProfileFocusCol >= 0 && powerProfileFocusCol < opts.length) {
                        PowerProfiles.profile = opts[powerProfileFocusCol];
                    }
                }
                return true;
            }
            return false;
        }

        // --- Tab 1: Monitor overview keyboard navigation ---
        if (tabIndex === tabMonitor && monitorSubView === "") {
            const k = event.key;
            if (k === Qt.Key_Left || k === Qt.Key_Right || k === Qt.Key_Up || k === Qt.Key_Down) {
                if (monitorFocusIndex < 0) {
                    monitorFocusIndex = 0;
                    return true;
                }
                if (k === Qt.Key_Right || k === Qt.Key_Left) {
                    if (monitorFocusIndex === 0) monitorFocusIndex = 1;
                    else if (monitorFocusIndex === 1) monitorFocusIndex = 0;
                    else if (monitorFocusIndex === 2) monitorFocusIndex = 3;
                    else if (monitorFocusIndex === 3) monitorFocusIndex = 2;
                } else if (k === Qt.Key_Down) {
                    if (monitorFocusIndex === 0) monitorFocusIndex = 2;
                    else if (monitorFocusIndex === 1) monitorFocusIndex = 3;
                    else if (monitorFocusIndex === 2 || monitorFocusIndex === 3) monitorFocusIndex = 4;
                    else if (monitorFocusIndex === 4) monitorFocusIndex = 5;
                    else if (monitorFocusIndex === 5 && hasTrayItems) monitorFocusIndex = 6;
                    else monitorFocusIndex = 0;
                } else if (k === Qt.Key_Up) {
                    if (monitorFocusIndex === 2) monitorFocusIndex = 0;
                    else if (monitorFocusIndex === 3) monitorFocusIndex = 1;
                    else if (monitorFocusIndex === 4) monitorFocusIndex = 2;
                    else if (monitorFocusIndex === 5) monitorFocusIndex = 4;
                    else if (monitorFocusIndex === 6) monitorFocusIndex = 5;
                    else monitorFocusIndex = hasTrayItems ? 6 : 5;
                }
                return true;
            }
            if (monitorFocusIndex >= 0 && (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space)) {
                const targets = ["cpu", "gpu", "ram", "disk", "network", "services", "tray"];
                if (targets[monitorFocusIndex]) openMonitorSubView(targets[monitorFocusIndex]);
                return true;
            }
            return false;
        }

        // --- Tab 2: Power keyboard navigation + shortcut keys (L/S/E/R/P) ---
        if (tabIndex !== tabPower) return false;
        const shortcutIdx = powerKeyToIndex(event.key);
        if (shortcutIdx >= 0) {
            if (!event.isAutoRepeat) startHold(shortcutIdx);
            return true;
        }
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            cancelHold();
            if (powerFocusIndex < 0) powerFocusIndex = 0;
            else powerFocusIndex = (powerFocusIndex % 2 === 0) ? (powerFocusIndex + 1) : (powerFocusIndex - 1);
            return true;
        }
        if (event.key === Qt.Key_Down) {
            cancelHold();
            if (powerFocusIndex < 0) powerFocusIndex = 0;
            else powerFocusIndex = (powerFocusIndex + 2) % 6;
            return true;
        }
        if (event.key === Qt.Key_Up) {
            cancelHold();
            if (powerFocusIndex < 0) powerFocusIndex = 4;
            else powerFocusIndex = (powerFocusIndex + 4) % 6;
            return true;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            if (!event.isAutoRepeat && powerFocusIndex >= 0) startHold(powerFocusIndex);
            return true;
        }
        return false;
    }

    function handleKeyReleased(event) {
        if (tabIndex !== tabPower) return false;
        const shortcutIdx = powerKeyToIndex(event.key);
        if (shortcutIdx >= 0 || event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            if (!event.isAutoRepeat) cancelHold();
            return true;
        }
        return false;
    }

    function onBrightness(reply) {
        brightnessAvailable = !!reply.available;
        if (brightnessAvailable) {
            brightnessValue = Math.min(1, Math.max(0, (reply.percent || 0) / 100));
        }
    }

    function onVpnStatus(reply) {
        vpnBusy = false;
        vpnAvailable = !!reply.available;
        vpnConnected = !!reply.connected;
        vpnStatus = reply.status || (vpnAvailable ? "Disconnected" : "Unavailable");
        vpnServer = reply.server || "";
        vpnIp = reply.ip || "";
        vpnTechnology = reply.technology || "";
        if (reply.city && reply.country) vpnLocation = reply.city + ", " + reply.country;
        else vpnLocation = reply.country || reply.server || "";
        if (reply.error) vpnError = reply.error;
    }

    function onVpnCountries(reply) {
        vpnCountries = reply.items || [];
    }

    function onVpnCities(reply) {
        vpnCitiesCountry = reply.country || "";
        vpnCities = reply.items || [];
    }

    function onVpnGroups(reply) {
        vpnGroups = reply.items || [];
    }

    function onVpnSettings(reply) {
        vpnSettings = reply;
        if (reply && reply.error) vpnError = reply.error;
        else if (reply && reply.available) vpnError = "";
    }

    function onVpnAccount(reply) {
        vpnAccount = reply;
        if (reply && reply.error) vpnError = reply.error;
        else if (reply && reply.loggedIn) vpnError = "";
        if (reply && reply.loginUrl && !RuntimeMode.preview) {
            Quickshell.execDetached(["xdg-open", reply.loginUrl]);
        }
    }

    function onWifiProfile(reply) {
        wifiProfile = reply;
    }

    function onWifiActionResult(reply) {
        wifiBusy = false;
        if (wifiSubView) wifiSubView.onActionResult(reply);
    }

    function onSystemStats(reply) {
        sysStats = reply;
        const cpuVal = Math.min(1, Math.max(0.05, (reply.cpu ? (reply.cpu.percent || 0) : 0) / 100));
        cpuHistory = cpuHistory.slice(1).concat([cpuVal]);
        if (reply.gpu && reply.gpu.available && reply.gpu.percent !== null && reply.gpu.percent !== undefined) {
            const gpuVal = Math.min(1, Math.max(0.05, reply.gpu.percent / 100));
            gpuHistory = gpuHistory.slice(1).concat([gpuVal]);
        }
        if (reply.net) {
            const mbps = (reply.net.downBps || 0) / (1024 * 1024);
            const norm = Math.min(1, Math.max(0.05, mbps / 8.0));
            netHistory = netHistory.slice(1).concat([norm]);
        }
    }

    function onMonitorDetail(reply) {
        if (reply.metric && reply.metric !== monitorSubView) return;
        monitorDetailLoading = false;
        monitorDetail = reply;
        if (reply.metric === "disk" && reply.scanning) {
            diskScanPollTimer.restart();
        }
    }

    function onNetworkDetail(reply) {
        monitorDetailLoading = false;
        // Preserve previous pingMs if this refresh didn't re-ping.
        if ((reply.pingMs === null || reply.pingMs === undefined) && networkDetail && networkDetail.pingMs !== null && networkDetail.pingMs !== undefined) {
            reply.pingMs = networkDetail.pingMs;
        }
        networkDetail = reply;
        const mbps = (reply.downBps || 0) / (1024 * 1024);
        const norm = Math.min(1, Math.max(0.05, mbps / 8.0));
        netHistory = netHistory.slice(1).concat([norm]);
    }

    function onServicesDetail(reply) {
        monitorDetailLoading = false;
        servicesDetail = reply;
    }

    function connectVpnTarget(target) {
        if (vpnBusy || !vpnAvailable || !sendCommand) return;
        vpnBusy = true;
        const cmd = { type: "vpnConnect" };
        if (target) cmd.target = target;
        sendCommand(JSON.stringify(cmd) + "\n");
    }

    function setBrightness(v) {
        const clamped = Math.min(1, Math.max(0.01, v));
        brightnessValue = clamped;
        if (sendCommand) {
            sendCommand(JSON.stringify({
                type: "brightnessSet",
                percent: Math.round(clamped * 100)
            }) + "\n");
        }
    }

    function toggleVpn() {
        if (vpnBusy || !vpnAvailable || !sendCommand) return;
        vpnBusy = true;
        sendCommand(JSON.stringify({ type: "vpnToggle" }) + "\n");
    }

    function tempBadgeBg(tempC) {
        if (tempC >= 80) return theme.softDanger;
        if (tempC >= 60) return theme.softWarning;
        return theme.softSuccess;
    }

    function tempBadgeFg(tempC) {
        if (tempC >= 80) return theme.danger;
        if (tempC >= 60) return theme.warning;
        return theme.success;
    }

    // The page card of the main tabs, its rail, and their footer under it.
    Rectangle {
        visible: panel.pageCard
        width: parent.width
        height: panel.pageCardHeight
        radius: 12
        color: panel.theme.softCard

        UiRail {
            x: 6
            y: 8
            theme: panel.theme
            items: [
                { icon: "tune", name: panel.tabLabels[0] },
                { icon: "show_chart", name: panel.tabLabels[1] },
                { icon: "power_settings_new", name: panel.tabLabels[2] }
            ]
            currentIndex: panel.tabIndex
            onSelected: idx => panel.openTab(idx)
        }
    }

    NotchHintFooter {
        visible: panel.pageCard && panel.hintRows.length > 0
        y: panel.pageCardHeight + 10
        width: parent.width
        theme: panel.theme
        expanded: panel.hintsExpanded
        rows: panel.hintRows
        onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
    }

    Column {
        anchors.fill: parent
        topPadding: panel.pageCard ? 6 : 0
        spacing: panel.pageCard ? 0 : 10

        UiPanelHeader {
            visible: panel.pageCard
            x: 38
            width: parent.width - 44
            theme: panel.theme
            title: panel.headerTitle
            subtitle: panel.headerSubtitle
            onCloseClicked: panel.closeRequested()
        }

        // --- Shared H3 Header (Ghost + Gradient Dot) ---
        NotchPanelHeader {
            visible: !panel.pageCard
            width: parent.width
            theme: panel.theme
            title: panel.headerTitle
            subtitle: panel.headerSubtitle
            showBack: (panel.tabIndex === panel.tabControl && panel.subView !== "")
                || (panel.tabIndex === panel.tabMonitor && panel.monitorSubView !== "")
            tabIcons: panel.tabIcons
            tabLabels: panel.tabLabels
            currentIndex: panel.tabIndex
            // Same path as Esc: steps out of a detail/menu before leaving the sub-view.
            onBackClicked: panel.handleEscape()
            onCloseClicked: panel.closeRequested()
            onTabSelected: idx => panel.openTab(idx)
        }

        // --- Active Tab Content ---
        // Keep vertical extent >= 360 so outgoing views are never sliced on
        // frame 0 when shrinking into a shorter sub-view (notchBody clips
        // smoothly along the animated height).
        Item {
            x: panel.pageCard ? 38 : 0
            width: parent.width - (panel.pageCard ? 44 : 0)
            height: Math.max(parent.height - NotchMetrics.panelHeaderHeight - 10, 360)
            clip: true

            // =================================================================
            // TAB 0: CONTROL CENTER (Bento 2+1 + Sliders + Battery/Profile Footer)
            // =================================================================
            IslandBatteryControl {
                id: controlTab
                anchors.fill: parent
                host: panel
            }

            // =================================================================
            // TAB 0 SUB-VIEWS: Wi-Fi / Bluetooth / Audio Output
            // =================================================================

            // --- Wi-Fi Sub-View ---
            NotchViewPane {
                id: wifiPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabControl && panel.subView === "wifi"
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 8

                Loader {
                    id: wifiLoader
                    width: parent.width
                    height: item ? item.preferredBodyHeight : 300
                    active: (panel.isOpen && wifiPane.active) || wifiPane.visible
                    sourceComponent: NotchControlWifi {
                        anchors.fill: parent
                        theme: panel.theme
                        wifiDevice: panel.wifiDevice
                        sortedNetworks: panel.sortedWifiNetworks
                        wifiProfile: panel.wifiProfile
                        wifiBusy: panel.wifiBusy
                        onRequestProfile: ssid => {
                            panel.wifiProfile = null;
                            if (panel.sendCommand) {
                                panel.sendCommand(JSON.stringify({ type: "wifiProfileGet", ssid: ssid }) + "\n");
                            }
                        }
                        onRequestProfileSet: (id, field, value) => {
                            if (panel.sendCommand) {
                                panel.sendCommand(JSON.stringify({
                                    type: "wifiProfileSet",
                                    id: id,
                                    field: field,
                                    value: value
                                }) + "\n");
                            }
                        }
                        onRequestForget: id => {
                            if (panel.sendCommand) {
                                panel.wifiBusy = true;
                                panel.sendCommand(JSON.stringify({ type: "wifiForget", id: id }) + "\n");
                            }
                        }
                        onRequestEnterpriseConnect: payload => {
                            if (panel.sendCommand) {
                                panel.wifiBusy = true;
                                const cmd = Object.assign({ type: "wifiConnectEnterprise" }, payload);
                                panel.sendCommand(JSON.stringify(cmd) + "\n");
                            }
                        }
                        onRequestHiddenConnect: (ssid, password) => {
                            if (panel.sendCommand) {
                                panel.wifiBusy = true;
                                panel.sendCommand(JSON.stringify({
                                    type: "wifiConnectHidden",
                                    ssid: ssid,
                                    password: password || ""
                                }) + "\n");
                            }
                        }
                        onFocusRestoreRequested: panel.focusRestoreRequested()
                    }
                }

                NotchHintFooter {
                    width: parent.width
                    theme: panel.theme
                    expanded: panel.hintsExpanded
                    onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                    rows: panel.hintsFor("wifi")
                }
                }
            }

            // --- Bluetooth Sub-View ---
            NotchViewPane {
                id: btPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabControl && panel.subView === "bluetooth"
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 8

                Loader {
                    id: btLoader
                    width: parent.width
                    height: item ? item.preferredBodyHeight : 300
                    active: (panel.isOpen && btPane.active) || btPane.visible
                    sourceComponent: NotchControlBluetooth {
                        anchors.fill: parent
                        theme: panel.theme
                        btAdapter: panel.btAdapter
                        sortedDevices: panel.sortedBtDevices
                    }
                }

                NotchHintFooter {
                    width: parent.width
                    theme: panel.theme
                    expanded: panel.hintsExpanded
                    onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                    rows: panel.hintsFor("bluetooth")
                }
                }
            }

            // --- Audio Output Sub-View (PipeWire Sinks) ---
            NotchControlAudioList {
                id: audioSubView
                anchors.fill: parent
                theme: panel.theme
                active: panel.tabIndex === panel.tabControl && panel.subView === "audio"
                slideDirection: panel.viewSlideDir
                devices: panel.audioSinks
                defaultDevice: panel.audioSink
                iconName: "volume_up"
                emptyText: "No audio outputs available"
                fallbackName: "Audio Output"
                viewFocused: panel.subView === "audio"
                focusIndex: panel.audioFocusIndex
                hintsExpanded: panel.hintsExpanded
                onHintsToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                onDeviceClicked: (device, index) => {
                    panel.audioFocusIndex = index;
                    panel.setDefaultAudioSink(device);
                }
            }

            // --- NordVPN Sub-View ---
            NotchViewPane {
                id: vpnPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabControl && panel.subView === "vpn"
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 8

                Loader {
                    id: vpnLoader
                    width: parent.width
                    height: item ? item.preferredBodyHeight : 112
                    active: (panel.isOpen && vpnPane.active) || vpnPane.visible
                    sourceComponent: NotchControlVpn {
                        anchors.fill: parent
                        theme: panel.theme
                        vpnAvailable: panel.vpnAvailable
                        vpnConnected: panel.vpnConnected
                        vpnStatus: panel.vpnStatus
                        vpnLocation: panel.vpnLocation
                        vpnServer: panel.vpnServer
                        vpnIp: panel.vpnIp
                        vpnTechnology: panel.vpnTechnology
                        vpnBusy: panel.vpnBusy
                        countries: panel.vpnCountries
                        cities: panel.vpnCities
                        citiesCountry: panel.vpnCitiesCountry
                        groups: panel.vpnGroups
                        settings: panel.vpnSettings
                        account: panel.vpnAccount
                        errorMessage: panel.vpnError
                        onClearError: panel.vpnError = ""
                        onToggleVpn: panel.toggleVpn()
                        onConnectTarget: target => panel.connectVpnTarget(target)
                        onRequestAccount: {
                            if (panel.sendCommand) panel.sendCommand(JSON.stringify({ type: "vpnAccount" }) + "\n");
                        }
                        onRequestLogin: {
                            if (panel.sendCommand) panel.sendCommand(JSON.stringify({ type: "vpnLogin" }) + "\n");
                        }
                        onRequestLogout: {
                            if (panel.sendCommand) panel.sendCommand(JSON.stringify({ type: "vpnLogout" }) + "\n");
                        }
                        onRequestCountries: {
                            if (panel.sendCommand) panel.sendCommand(JSON.stringify({ type: "vpnCountries" }) + "\n");
                        }
                        onRequestCities: country => {
                            if (panel.sendCommand) panel.sendCommand(JSON.stringify({ type: "vpnCities", country: country }) + "\n");
                        }
                        onRequestGroups: {
                            if (panel.sendCommand) panel.sendCommand(JSON.stringify({ type: "vpnGroups" }) + "\n");
                        }
                        onRequestSettings: {
                            if (panel.sendCommand) panel.sendCommand(JSON.stringify({ type: "vpnSettings" }) + "\n");
                        }
                        onRequestSetSetting: (key, value) => {
                            if (panel.sendCommand) {
                                panel.sendCommand(JSON.stringify({ type: "vpnSet", key: key, value: value }) + "\n");
                            }
                        }
                        onFocusRestoreRequested: panel.focusRestoreRequested()
                    }
                }

                NotchHintFooter {
                    width: parent.width
                    theme: panel.theme
                    expanded: panel.hintsExpanded
                    onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                    rows: panel.hintsFor("vpn")
                }
                }
            }

            // --- Microphone Input Sub-View (PipeWire Sources) ---
            NotchControlAudioList {
                id: micSubView
                anchors.fill: parent
                theme: panel.theme
                active: panel.tabIndex === panel.tabControl && panel.subView === "mic"
                slideDirection: panel.viewSlideDir
                devices: panel.audioSources
                defaultDevice: panel.audioSource
                iconName: "mic"
                emptyText: "No microphone inputs available"
                fallbackName: "Microphone"
                viewFocused: panel.subView === "mic"
                focusIndex: panel.audioFocusIndex
                hintsExpanded: panel.hintsExpanded
                onHintsToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                onDeviceClicked: (device, index) => {
                    panel.audioFocusIndex = index;
                    panel.setDefaultAudioSource(device);
                }
            }

            // =================================================================
            // TAB 1: MONITOR (Hybrid C: CPU/GPU rings + RAM/DISK bars + Services + Tray)
            // =================================================================
            IslandBatteryMonitor {
                id: monitorTab
                anchors.fill: parent
                host: panel
            }

            // --- Monitor Detail Sub-View: Bento Cockpit (CPU/GPU/RAM) ---
            NotchViewPane {
                id: procPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabMonitor
                    && (panel.monitorSubView === "cpu"
                        || panel.monitorSubView === "gpu"
                        || panel.monitorSubView === "ram")
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 8

                Loader {
                    id: procLoader
                    width: parent.width
                    height: 300
                    active: (panel.isOpen && procPane.active) || procPane.visible
                    sourceComponent: NotchMonitorProcesses {
                        anchors.fill: parent
                        theme: panel.theme
                        metric: (panel.monitorSubView === "cpu"
                            || panel.monitorSubView === "gpu"
                            || panel.monitorSubView === "ram")
                            ? panel.monitorSubView : "cpu"
                        sysStats: panel.sysStats
                        monitorDetail: panel.monitorDetail
                        cpuHistory: panel.cpuHistory
                        gpuHistory: panel.gpuHistory
                        loading: panel.monitorDetailLoading
                        grouped: panel.monitorGrouped
                        onGroupedToggled: g => {
                            panel.monitorGrouped = g;
                            panel.monitorDetailLoading = true;
                            panel.requestMonitorDetail(panel.monitorSubView, false);
                        }
                        onRefreshRequested: {
                            panel.monitorDetailLoading = true;
                            panel.requestMonitorDetail(panel.monitorSubView, false);
                        }
                        onKillProcessRequested: pid => panel.killMonitorProcess(pid)
                        onFocusRestoreRequested: panel.focusRestoreRequested()
                    }
                }

                NotchHintFooter {
                    width: parent.width
                    theme: panel.theme
                    expanded: panel.hintsExpanded
                    onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                    rows: panel.hintsFor(panel.monitorSubView === "" ? "cpu" : panel.monitorSubView)
                }
                }
            }

            // --- Monitor Detail Sub-View: Proportional Breakdown Bar (Disk) ---
            NotchViewPane {
                id: diskPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabMonitor && panel.monitorSubView === "disk"
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 8

                Loader {
                    id: diskLoader
                    width: parent.width
                    height: 300
                    active: (panel.isOpen && diskPane.active) || diskPane.visible
                    sourceComponent: NotchMonitorDisk {
                        anchors.fill: parent
                        theme: panel.theme
                        sysStats: panel.sysStats
                        monitorDetail: panel.monitorDetail
                        diskPath: panel.monitorDiskPath
                        onDiskPathSelected: p => {
                            panel.monitorDiskPath = p;
                            panel.requestMonitorDetail("disk", false);
                        }
                        onRefreshRequested: {
                            panel.monitorDetailLoading = true;
                            panel.requestMonitorDetail("disk", true);
                        }
                        onFocusRestoreRequested: panel.focusRestoreRequested()
                    }
                }

                NotchHintFooter {
                    width: parent.width
                    theme: panel.theme
                    expanded: panel.hintsExpanded
                    onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                    rows: panel.hintsFor("disk")
                }
                }
            }

            // --- Monitor Detail Sub-View: Network & Wi-Fi Inspector ---
            NotchViewPane {
                id: netPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabMonitor && panel.monitorSubView === "network"
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 8

                Loader {
                    id: netLoader
                    width: parent.width
                    height: 300
                    active: (panel.isOpen && netPane.active) || netPane.visible
                    sourceComponent: NotchMonitorNetwork {
                        anchors.fill: parent
                        theme: panel.theme
                        networkDetail: panel.networkDetail
                        netHistory: panel.netHistory
                        loading: panel.monitorDetailLoading
                        onRefreshRequested: {
                            panel.monitorDetailLoading = true;
                            panel.requestNetworkDetail(false);
                        }
                        onPingRequested: panel.requestNetworkDetail(true)
                        onFocusRestoreRequested: panel.focusRestoreRequested()
                    }
                }

                NotchHintFooter {
                    width: parent.width
                    theme: panel.theme
                    expanded: panel.hintsExpanded
                    onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                    rows: panel.hintsFor("network")
                }
                }
            }

            // --- Monitor Detail Sub-View: Systemd Services Inspector ---
            NotchViewPane {
                id: svcPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabMonitor && panel.monitorSubView === "services"
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 8

                Loader {
                    id: svcLoader
                    width: parent.width
                    height: 300
                    active: (panel.isOpen && svcPane.active) || svcPane.visible
                    sourceComponent: NotchMonitorServices {
                        anchors.fill: parent
                        theme: panel.theme
                        servicesDetail: panel.servicesDetail
                        loading: panel.monitorDetailLoading
                        onRefreshRequested: {
                            panel.monitorDetailLoading = true;
                            panel.requestServicesDetail();
                        }
                        onServiceActionRequested: (unit, scope, action) => {
                            panel.runServiceAction(unit, scope, action);
                        }
                        onFocusRestoreRequested: panel.focusRestoreRequested()
                    }
                }

                NotchHintFooter {
                    width: parent.width
                    theme: panel.theme
                    expanded: panel.hintsExpanded
                    onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                    rows: panel.hintsFor("services")
                }
                }
            }

            // --- Monitor Detail Sub-View: System Tray Background Apps Manager ---
            NotchViewPane {
                id: trayPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabMonitor && panel.monitorSubView === "tray"
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 8

                Loader {
                    id: trayLoader
                    width: parent.width
                    height: panel.trayBodyHeight
                    active: (panel.isOpen && trayPane.active) || trayPane.visible
                    sourceComponent: NotchMonitorTray {
                        anchors.fill: parent
                        theme: panel.theme
                        windows: panel.windows
                        onFocusWindowRequested: id => {
                            if (panel.sendCommand) {
                                panel.sendCommand(JSON.stringify({ type: "focusWindow", id: id }) + "\n");
                            }
                        }
                        onCloseWindowRequested: id => {
                            if (panel.sendCommand) {
                                panel.sendCommand(JSON.stringify({ type: "closeWindow", id: id }) + "\n");
                            }
                        }
                        onCloseNotchRequested: panel.closeRequested()
                    }
                }

                NotchHintFooter {
                    width: parent.width
                    theme: panel.theme
                    expanded: panel.hintsExpanded
                    onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
                    rows: panel.hintsFor("tray")                }
                }
            }

            // =================================================================
            // TAB 2: POWER (Big 2x3 Grid, 750ms Hold-to-Confirm)
            // =================================================================
            IslandBatteryPower {
                id: powerTab
                anchors.fill: parent
                host: panel
            }
        }
    }
}
