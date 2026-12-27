// UI kit › Panels page: the REAL Island (idle notch, panels, tabs, takeovers)
// running on a mock daemon, with the theme and polarity picked in the Theme panel (the page follows the system theme).
// Click the notch, switch panels and tabs, use the keyboard: it behaves like
// the desktop, only the data is sample data and nothing leaves the gallery
// (the Theme panel switches the preview theme and polarity, not the desktop).
// The side menu jumps straight to a state: add a row there whenever a
// panel gains a tab, sub-view or state (it is also what `gallery-smoke` walks).
import QtQuick
import QtQuick.Window
import Quickshell
import "../../notch/qml"

Item {
    id: page

    // Jumps: `o` panel owner, `tab`, and an optional `setup(panel, daemon)`
    // that puts the panel in the state (sub-view, segment, mock scenario).
    readonly property var jumps: [
        {
            t: "Media › Now Playing",
            o: "media",
            tab: 0
        },
        {
            t: "Media › Output & Players",
            o: "media",
            tab: 1
        },
        {
            t: "Control Center › Overview",
            o: "battery",
            tab: 0
        },
        {
            t: "Control Center › Devices › Wi-Fi",
            o: "battery",
            tab: 0,
            setup: c => c.openSubView("wifi")
        },
        {
            t: "Control Center › Devices › Wi-Fi › Enterprise form",
            o: "battery",
            tab: 0,
            setup: c => {
                c.openSubView("wifi");
                c.wifiSubView.viewMode = "enterprise";
            }
        },
        {
            t: "Control Center › Devices › Wi-Fi › Hidden network form",
            o: "battery",
            tab: 0,
            setup: c => {
                c.openSubView("wifi");
                c.wifiSubView.viewMode = "hidden";
            }
        },
        {
            t: "Control Center › Devices › Wi-Fi › Network details",
            o: "battery",
            tab: 0,
            setup: c => {
                c.openSubView("wifi");
                c.wifiSubView.detailSsid = "Home-5G";
                c.wifiSubView.viewMode = "detail";
            }
        },
        {
            t: "Control Center › Devices › Bluetooth",
            o: "battery",
            tab: 0,
            setup: c => UiKitMocks.openBluetooth(c, false)
        },
        {
            t: "Control Center › Devices › Bluetooth › Device details",
            o: "battery",
            tab: 0,
            setup: c => UiKitMocks.openBluetooth(c, true)
        },
        {
            t: "Control Center › NordVPN › Locations",
            o: "battery",
            tab: 0,
            setup: c => UiKitMocks.openVpn(c, "")
        },
        {
            t: "Control Center › NordVPN › Locations › Cities",
            o: "battery",
            tab: 0,
            setup: c => {
                UiKitMocks.openVpn(c, "");
                c.vpnView.selectedCountryTarget = "Germany";
                c.vpnView.selectedCountryLabel = "Germany";
                c.onVpnCities(UiKitMocks.mockCities);
            }
        },
        {
            t: "Control Center › NordVPN › Groups",
            o: "battery",
            tab: 0,
            setup: c => UiKitMocks.openVpn(c, "groups")
        },
        {
            t: "Control Center › NordVPN › Settings",
            o: "battery",
            tab: 0,
            setup: c => UiKitMocks.openVpn(c, "settings")
        },
        {
            t: "Control Center › NordVPN › Settings › Kill Switch armed",
            o: "battery",
            tab: 0,
            setup: c => {
                UiKitMocks.openVpn(c, "settings");
                c.vpnView.settingsFocusRow = 1;
                c.vpnView.toggleKillSwitch(false);
            }
        },
        {
            t: "Control Center › Devices › Audio outputs",
            o: "battery",
            tab: 0,
            setup: c => c.openSubView("audio")
        },
        {
            t: "Control Center › Devices › Microphone inputs",
            o: "battery",
            tab: 0,
            setup: c => c.openSubView("mic")
        },
        {
            t: "Monitor › Overview",
            o: "battery",
            tab: 1,
            setup: c => c.onSystemStats(UiKitMocks.mockStats)
        },
        {
            t: "Monitor › Metrics › CPU",
            o: "battery",
            tab: 1,
            setup: c => UiKitMocks.openMonitor(c, "cpu", UiKitMocks.mockProc("cpu"))
        },
        {
            t: "Monitor › Metrics › CPU › Kill armed",
            o: "battery",
            tab: 1,
            setup: c => {
                UiKitMocks.openMonitor(c, "cpu", UiKitMocks.mockProc("cpu"));
                c.procSubView.handleKeyPressed({
                    key: Qt.Key_K,
                    isAutoRepeat: false
                });
            }
        },
        {
            t: "Monitor › Metrics › GPU",
            o: "battery",
            tab: 1,
            setup: c => UiKitMocks.openMonitor(c, "gpu", UiKitMocks.mockProc("gpu"))
        },
        {
            t: "Monitor › Metrics › RAM",
            o: "battery",
            tab: 1,
            setup: c => UiKitMocks.openMonitor(c, "ram", UiKitMocks.mockProc("ram"))
        },
        {
            t: "Monitor › Metrics › Disk",
            o: "battery",
            tab: 1,
            setup: c => UiKitMocks.openMonitor(c, "disk", UiKitMocks.mockDisk)
        },
        {
            t: "Monitor › Metrics › Network",
            o: "battery",
            tab: 1,
            setup: c => UiKitMocks.openMonitor(c, "network", UiKitMocks.mockNet)
        },
        {
            t: "Monitor › Services › List",
            o: "battery",
            tab: 1,
            setup: c => UiKitMocks.openMonitor(c, "services", UiKitMocks.mockServices)
        },
        {
            t: "Monitor › Services › Expanded unit",
            o: "battery",
            tab: 1,
            setup: c => {
                UiKitMocks.openMonitor(c, "services", UiKitMocks.mockServices);
                c.servicesView.expandedUnit = "pipewire.service";
            }
        },
        {
            t: "Monitor › Services › Stop armed",
            o: "battery",
            tab: 1,
            setup: c => {
                UiKitMocks.openMonitor(c, "services", UiKitMocks.mockServices);
                c.servicesView.expandedUnit = "pipewire.service";
                c.servicesView.requestAction({
                    unit: "pipewire.service",
                    scope: "user",
                    active: true
                }, "stop", false);
            }
        },
        {
            t: "Monitor › Tray › Background apps",
            o: "battery",
            tab: 1,
            setup: c => UiKitMocks.openMonitor(c, "tray", null)
        },
        {
            t: "Power › Tiles › Hold to confirm",
            o: "battery",
            tab: 2
        },
        {
            t: "Theme › Themes",
            o: "theme",
            tab: 0
        },
        {
            t: "Theme › Studio",
            o: "theme",
            tab: 1
        },
        {
            t: "Theme › Night & Paper",
            o: "theme",
            tab: 2
        },
        {
            t: "Clock › Today › Overview",
            o: "clock",
            tab: 0,
            setup: null
        },
        {
            t: "Clock › Today › No place yet",
            o: "clock",
            tab: 0,
            setup: (c, d) => {
                d.scenario = "noPlaces";
                c.refreshAll();
            }
        },
        {
            t: "Clock › Today › Weather unavailable",
            o: "clock",
            tab: 0,
            setup: (c, d) => {
                d.scenario = "offline";
                c.refreshAll();
            }
        },
        {
            t: "Clock › Weather › Offline",
            o: "clock",
            tab: 0,
            setup: (c, d) => {
                d.scenario = "offline";
                c.refreshAll();
                c.pushView("weather");
            }
        },
        {
            t: "Clock › Weather › Now",
            o: "clock",
            tab: 0,
            setup: c => {
                c.pushView("weather");
            }
        },
        {
            t: "Clock › Weather › Hourly",
            o: "clock",
            tab: 0,
            setup: c => {
                c.pushView("weather");
                c.weatherSeg = 1;
                c.scrubIndex = 7;
            }
        },
        {
            t: "Clock › Weather › 7 days",
            o: "clock",
            tab: 0,
            setup: c => {
                c.pushView("weather");
                c.weatherSeg = 2;
            }
        },
        {
            t: "Clock › Weather › Places",
            o: "clock",
            tab: 0,
            setup: c => {
                c.pushView("weather");
                c.pushView("places");
            }
        },
        {
            t: "Clock › Weather › Places search",
            o: "clock",
            tab: 0,
            setup: c => {
                c.pushView("places");
                c.placeQuery = "Lisb";
                c.onPlacesSearch(UiKitMocks.mockPlaceSearch);
            }
        },
        {
            t: "Clock › Calendar › Agenda",
            o: "clock",
            tab: 0,
            setup: c => {
                c.pushView("calendar");
            }
        },
        {
            t: "Clock › Calendar › Day",
            o: "clock",
            tab: 0,
            setup: c => {
                c.pushView("calendar");
                c.calendarSeg = 1;
            }
        },
        {
            t: "Clock › Calendar › Tasks",
            o: "clock",
            tab: 0,
            setup: c => {
                c.pushView("calendar");
                c.calendarSeg = 2;
            }
        },
        {
            t: "Clock › Calendar › New event",
            o: "clock",
            tab: 0,
            setup: c => {
                c.pushView("calendar");
                c.pushView("event");
            }
        },
        {
            t: "Clock › Wellbeing › Setup",
            o: "clock",
            tab: 1,
            setup: null
        },
        {
            t: "Clock › Wellbeing › Focus running",
            o: "clock",
            tab: 1,
            setup: c => {
                c.wellbeing.draftName = "Write the docs";
                c.wellbeing.startFocus();
                c.wellbeing.cycleDone = 2;
                c.wellbeing.remaining = 900;
            }
        },
        {
            t: "Clock › Wellbeing › Break",
            o: "clock",
            tab: 1,
            setup: c => {
                c.wellbeing.sessionName = "Write the docs";
                c.wellbeing.cycleDone = 1;
                c.wellbeing.beginBreak();
                c.wellbeing.remaining = 195;
            }
        },
        {
            t: "Clock › Wellbeing › Manual break wait",
            o: "clock",
            tab: 1,
            setup: c => {
                c.wellbeing.sessionName = "Write the docs";
                c.wellbeing.cycleDone = 1;
                c.wellbeing.awaiting = "break";
            }
        },
        {
            t: "Clock › Focus › History",
            o: "clock",
            tab: 1,
            setup: c => {
                c.pushView("focus");
            }
        },
        {
            t: "Clock › Focus › History, no sessions",
            o: "clock",
            tab: 1,
            setup: (c, d) => {
                d.scenario = "noSessions";
                c.pushView("focus");
            }
        },
        {
            t: "Clock › Focus › Rules",
            o: "clock",
            tab: 1,
            setup: c => {
                c.pushView("focus");
                c.focusSeg = 1;
            }
        },
        {
            t: "Clock › Screen time › Day",
            o: "clock",
            tab: 1,
            setup: c => {
                c.pushView("screentime");
            }
        },
        {
            t: "Clock › Screen time › Week",
            o: "clock",
            tab: 1,
            setup: c => {
                c.pushView("screentime");
                c.screenSeg = 1;
            }
        },
        {
            t: "Clock › Screen time › Week, 2 weeks ago",
            o: "clock",
            tab: 1,
            setup: c => {
                c.pushView("screentime");
                c.screenSeg = 1;
                c.screenWeekShift = -2;
            }
        },
        {
            t: "Clock › Screen time › Day, no apps",
            o: "clock",
            tab: 1,
            setup: (c, d) => {
                d.scenario = "noScreenTime";
                c.pushView("screentime");
            }
        },
        {
            t: "Clock › Screen time › Week, no apps",
            o: "clock",
            tab: 1,
            setup: (c, d) => {
                d.scenario = "noScreenTime";
                c.pushView("screentime");
                c.screenSeg = 1;
            }
        },
        {
            t: "Clock › Launcher › Grid",
            o: "clock",
            tab: 2,
            keepFocus: true,
            setup: c => {
                c.setLauncherView("grid");
                c.launcherFocusRequested();
            }
        },
        {
            t: "Clock › Launcher › List",
            o: "clock",
            tab: 2,
            keepFocus: true,
            setup: c => {
                c.setLauncherView("list");
                c.launcherFocusRequested();
            }
        },
        {
            t: "Clock › Launcher › Search",
            o: "clock",
            tab: 2,
            keepFocus: true,
            setup: c => {
                c.setLauncherView("grid");
                c.searchQuery = "o";
                c.requestSearch("o");
                c.launcherFocusRequested();
            }
        }
    ]

    // `lomo-gallery shot ... <key>...`: the keys go straight to the panel's handlers, as `Island`
    // dispatches them, so no synthetic key press reaches the desktop (it works in a factory run).
    readonly property var namedKeys: ({
            Up: Qt.Key_Up,
            Down: Qt.Key_Down,
            Left: Qt.Key_Left,
            Right: Qt.Key_Right,
            Return: Qt.Key_Return,
            Escape: Qt.Key_Escape,
            Delete: Qt.Key_Delete,
            BackSpace: Qt.Key_Backspace,
            Tab: Qt.Key_Tab,
            space: Qt.Key_Space,
            slash: Qt.Key_Slash
        })

    function pressKey(name) {
        const panel = island.activePanel;
        const single = name.length === 1;
        const key = single ? name.toUpperCase().charCodeAt(0) : namedKeys[name];
        if (!panel || key === undefined) {
            console.warn("UIKIT-KEY-UNKNOWN: " + name);
            return;
        }
        if (key === Qt.Key_Escape) {
            if (!(panel.handleEscape && panel.handleEscape()))
                island.closePanel();
            return;
        }
        panel.handleKeyPressed({
            key: key,
            text: single ? name : name === "space" ? " " : name === "slash" ? "/" : "",
            modifiers: Qt.NoModifier,
            isAutoRepeat: false,
            accepted: false
        });
    }

    // The keys, one per tick, once the view has loaded; then the capture of the panel alone.
    Timer {
        interval: 250
        repeat: true
        running: !UiKitState.smoke && (UiKitState.keys.length > 0 || UiKitState.shotPath !== "")
        // Ticks to wait for the view to load and slide in, then again after the last key.
        property int wait: 4
        property int next: 0
        onTriggered: {
            if (wait > 0) {
                wait -= 1;
            } else if (next < UiKitState.keys.length) {
                page.pressKey(UiKitState.keys[next]);
                next += 1;
                if (next === UiKitState.keys.length)
                    wait = 3;
            } else {
                running = false;
                if (UiKitState.shotPath !== "")
                    page.capture(UiKitState.shotPath);
            }
        }
    }

    // Saves the top-centre rectangle of the preview that holds the open notch, at the output's pixel density
    // whatever the preview's scale.
    function capture(path) {
        const margin = 24;
        const w = Math.min(screen.width, island.targetBodyWidth + 2 * island.targetEarRadius + 2 * margin);
        const h = Math.min(screen.height, island.targetHeight + margin);
        crop.sourceRect = Qt.rect((screen.width - w) / 2, 0, w, h);
        crop.width = w;
        crop.height = h;
        const ratio = Screen.devicePixelRatio;
        Qt.callLater(() => crop.grabToImage(result => {
                if (result.saveToFile(path))
                    console.log("UIKIT-SHOT-DONE");
                else
                    console.warn("UIKIT-SHOT-FAILED: " + path);
            }, Qt.size(Math.round(w * ratio), Math.round(h * ratio))));
    }

    // Titles read "Group › Section › Item": the group is a panel, the section
    // heads a run of items, the item is what the row shows.
    function groupOf(t) {
        return t.split(" › ")[0];
    }

    property int current: -1

    function jump(i) {
        const j = jumps[i];
        current = i;
        daemon.scenario = "normal";
        island.closePanel();
        island.openPanel(j.o, j.tab);
        Qt.callLater(() => {
            const panel = island.panelMap[j.o];
            if (j.setup)
                j.setup(panel, daemon);
            if (!j.keepFocus)
                island.forceActiveFocus();
        });
    }

    // `gallery-smoke` check: every visible shortcut footer sits inside the panel's
    // target height (its collapsed bar at least). A fixed-height Loader under an
    // adaptive panel pushes the footer out of the notch's clip, where it loads
    // cleanly and cannot be seen. Logs `UIKIT-FOOTER-CLIPPED`, which the smoke fails on.
    // `footerOvershoot` measures it now; the walk below measures again until two samples
    // agree, because a view loads, binds its height and slides in over a few frames and
    // how many depends on the machine's load, not on the layout.
    function footerOvershoot(i) {
        const j = jumps[i];
        const panel = island.panelMap[j.o];
        if (!panel || typeof panel.preferredHeight !== "number")
            return [];
        const limit = panel.preferredHeight - 66;
        const clipped = [];
        const walk = item => {
            for (let k = 0; k < item.children.length; k++) {
                const c = item.children[k];
                // UiHintFooter, by its properties.
                if (c.rowCount !== undefined && c.toggleKey !== undefined && c.visible && c.rowCount > 0) {
                    const bottom = c.mapToItem(panel, 0, 0).y + c.collapsedHeight;
                    if (bottom > limit + 1)
                        clipped.push(Math.round(bottom - limit));
                }
                walk(c);
            }
        };
        walk(panel);
        return clipped;
    }

    function reportFooter(i, clipped) {
        if (clipped.length > 0)
            console.warn("UIKIT-FOOTER-CLIPPED: " + jumps[i].t + " (" + clipped.join(", ") + " px below the panel)");
    }

    // `gallery-smoke`: walk every jump once, then report. A state with its footer inside the panel is
    // done at once (a transient state that is already right is right); one that is not is measured again
    // until `settleTicks` ticks have passed, because a view that loads slowly (a busy machine) is wrong for
    // longer than any two equal samples, and only what is still wrong at the end is a defect.
    Timer {
        interval: 150
        running: UiKitState.smoke && page.visible
        repeat: true
        property int current: -1
        property int ticks: 0
        readonly property int settleTicks: 30
        onTriggered: {
            if (current >= 0) {
                const now = page.footerOvershoot(current);
                ticks += 1;
                if (now.length > 0 && ticks < settleTicks)
                    return;
                page.reportFooter(current, now);
            }
            if (current + 1 < page.jumps.length) {
                current += 1;
                ticks = 0;
                page.jump(current);
            } else {
                running = false;
                UiKitState.panelsDone = true;
            }
        }
    }

    // ---- Side menu: the states, grouped by panel ----
    // Group = the first part of a title ("Clock"), item = the rest.
    readonly property var tree: {
        const groups = [];
        const where = [];
        for (let i = 0; i < jumps.length; i++) {
            const g = groupOf(jumps[i].t);
            let gi = groups.findIndex(x => x.title === g);
            if (gi < 0) {
                groups.push({
                    title: g,
                    items: [],
                    jumpIndexes: []
                });
                gi = groups.length - 1;
            }
            const parts = jumps[i].t.split(" › ").slice(1);
            groups[gi].items.push(parts.length >= 2 ? {
                section: parts[0],
                title: parts.slice(1).join(" › ")
            } : {
                section: "",
                title: parts.length === 1 ? parts[0] : g
            });
            groups[gi].jumpIndexes.push(i);
            where.push([gi, groups[gi].items.length - 1]);
        }
        return {
            groups: groups,
            where: where
        };
    }

    UiKitSidebar {
        id: side
        x: 20
        height: parent.height
        open: UiKitState.sidebarOpen
        visible: !UiKitState.bare
        groups: page.tree.groups
        currentGroup: page.current >= 0 ? page.tree.where[page.current][0] : -1
        currentItem: page.current >= 0 ? page.tree.where[page.current][1] : -1
        onItemClicked: (g, k) => page.jump(page.tree.groups[g].jumpIndexes[k])
    }

    // ---- The desktop: a preview of the screen with a sample wallpaper, the
    // frame and the real Island on a mock daemon. Same logical size as the real
    // output, scaled down to fit the page. The theme and polarity are chosen in
    // the Theme panel inside the preview, like on the desktop. ----
    readonly property real screenW: UiKitState.bare ? width : Quickshell.screens.length > 0 ? Quickshell.screens[0].width : 1536
    readonly property real screenH: UiKitState.bare ? height : Quickshell.screens.length > 0 ? Quickshell.screens[0].height : 864

    Item {
        id: area
        x: UiKitState.bare ? 0 : side.x + side.width + 10
        width: UiKitState.bare ? parent.width : parent.width - x - 20
        height: parent.height

        Item {
            id: screen
            width: page.screenW
            height: page.screenH
            scale: UiKitState.bare ? 1 : Math.min(1, area.width / width, (area.height - 30) / height)
            transformOrigin: Item.TopLeft
            x: (area.width - width * scale) / 2

            // The screen, clipped to a rounded rectangle like a display.
            Rectangle {
                anchors.fill: parent
                radius: UiKitState.bare ? 0 : 10
                color: UiKitState.activeSrc.bg || "black"
                clip: true

                // Sample wallpaper: a gradient in the theme's colours.
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: UiKitState.theme.wallpaper[0]
                        }
                        GradientStop {
                            position: 0.55
                            color: UiKitState.theme.wallpaper[1]
                        }
                        GradientStop {
                            position: 1.0
                            color: UiKitState.theme.wallpaper[2]
                        }
                    }
                }

                ScreenFrameArt {
                    anchors.fill: parent
                    thickness: 4
                    frameColor: island.notchTheme.bg
                }

                Island {
                    id: island
                    theme: UiKitState.activeSrc
                    withAlpha: UiKitState.withAlpha
                    notificationServer: false
                    previewSinks: UiKitMocks.mockSinks
                    previewSources: UiKitMocks.mockSources
                    frameThickness: 4
                    workspaces: [
                        {
                            id: 1,
                            idx: 1,
                            name: null,
                            output: "eDP-1",
                            active: true,
                            focused: true,
                            occupied: true,
                            urgent: false
                        },
                        {
                            id: 2,
                            idx: 2,
                            name: null,
                            output: "eDP-1",
                            active: false,
                            focused: false,
                            occupied: true,
                            urgent: false
                        },
                        {
                            id: 3,
                            idx: 3,
                            name: null,
                            output: "eDP-1",
                            active: false,
                            focused: false,
                            occupied: true,
                            urgent: false
                        }
                    ]
                    windows: UiKitMocks.mockWindows
                    focusedWindow: ({
                            id: 1,
                            title: "UI kit gallery",
                            appId: "dev.zed.Zed"
                        })
                    clockText: clock.hhmm
                    clockSecondsText: clock.hhmmss
                    dateText: clock.date
                    mediaPlayer: null
                    sendCommand: line => daemon.send(line)
                    onPanelOpenChanged: if (panelOpen)
                        Qt.callLater(() => island.forceActiveFocus())
                }
            }

            // The display's outline.
            Rectangle {
                anchors.fill: parent
                visible: !UiKitState.bare
                radius: 10
                color: "transparent"
                border.width: 1 / screen.scale
                border.color: UiKitState.chrome.stroke
            }
        }

        Text {
            visible: !UiKitState.bare
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Preview of the screen · click the notch to open a panel · Esc closes · sample data only"
            color: UiKitState.chrome.fgMuted
            font.pixelSize: 11
        }
    }

    // Behind the preview: only `capture` reads it.
    ShaderEffectSource {
        id: crop
        z: -1
        sourceItem: screen
        live: UiKitState.shotPath !== ""
    }

    UiKitDaemon {
        id: daemon
        island: island
        palettes: UiKitState.palettes
    }

    QtObject {
        id: clock
        property string hhmm: Qt.formatDateTime(new Date(), "HH:mm")
        property string hhmmss: Qt.formatDateTime(new Date(), "HH:mm:ss")
        property string date: Qt.formatDateTime(new Date(), "ddd dd MMM").toUpperCase()
    }

    Timer {
        interval: 1000
        running: page.visible
        repeat: true
        onTriggered: {
            const now = new Date();
            clock.hhmm = Qt.formatDateTime(now, "HH:mm");
            clock.hhmmss = Qt.formatDateTime(now, "HH:mm:ss");
            clock.date = Qt.formatDateTime(now, "ddd dd MMM").toUpperCase();
        }
    }

    // First look: the state named by LOMO_GALLERY_JUMP, else the clock panel's
    // Today tab, as the desktop opens it.
    Component.onCompleted: {
        // The gallery never writes the desktop's remembered Grid/List choice.
        island.clockPanel.persistLauncherView = false;
        if (UiKitState.smoke)
            return;
        const wanted = UiKitState.initialJump !== "" ? UiKitState.initialJump : "Clock › Today › Overview";
        const i = jumps.findIndex(j => j.t === wanted || j.t.indexOf(wanted) >= 0);
        Qt.callLater(() => page.jump(Math.max(0, i)));
    }
}
