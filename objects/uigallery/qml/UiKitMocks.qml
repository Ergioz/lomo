// Mock daemon data for the UI kit gallery: replies in the shapes `lomo-ctl
// daemon` sends, relative to the current time, plus helpers that feed a panel
// with them and open a given sub-view. Sample data only.
pragma Singleton
import QtQuick
import "../../notch/notchclock/qml"

QtObject {
    readonly property var mockStats: ({
        cpu: { percent: 37, freqGhz: 3.2, cores: 8, load1: 1.2, tempC: 58 },
        gpu: { available: true, name: "Radeon 780M", percent: 12, freqGhz: 1.1, tempC: 49 },
        ram: { usedGb: 9.4, totalGb: 16, swapUsedGb: 0.2, percent: 58 },
        disk: { usedGb: 312, totalGb: 512, percent: 61 },
        net: { iface: "wlan0", downBps: 1258291, upBps: 86016, downLabel: "1.2 MB/s", upLabel: "84 KB/s", rxTotalLabel: "4.1 GB", txTotalLabel: "380 MB", dbm: -52 },
        services: [{ name: "lomo-ctl", active: true }, { name: "NetworkMgr", active: true }, { name: "pipewire", active: true }, { name: "docker", active: false }]
    })
    // Audio devices shaped like PipeWire nodes (`id` cannot be a QML property); `audio` is an object,
    // so volume and mute change on the fake.
    component MockAudio: QtObject {
        property real volume: 0.6
        property bool muted: false
    }
    readonly property list<QtObject> mockAudio: [MockAudio {}, MockAudio {}, MockAudio {}, MockAudio {}, MockAudio {}]
    readonly property var mockSinks: [
        { id: 41, nickname: "Speakers", description: "Built-in Audio Analog Stereo", audio: mockAudio[0] },
        { id: 42, nickname: "", description: "WH-1000XM4", audio: mockAudio[1] },
        { id: 43, nickname: "", description: "Radeon High Definition Audio Digital Stereo (HDMI)", audio: mockAudio[2] }
    ]
    readonly property var mockSources: [
        { id: 51, nickname: "Internal Microphone", description: "Built-in Audio Analog Stereo", audio: mockAudio[3] },
        { id: 52, nickname: "", description: "WH-1000XM4", audio: mockAudio[4] }
    ]

    function mockProc(metric) {
        return {
            metric: metric, path: "~", totalLabel: "37%", scanning: false, files: [],
            items: [
                { name: "firefox", pid: 2231, ratio: 0.42, value: "42%", detail: "1.2 GB" },
                { name: "quickshell", pid: 2114, ratio: 0.18, value: "18%", detail: "310 MB" },
                { name: "niri", pid: 1022, ratio: 0.07, value: "7%", detail: "120 MB" },
                { name: "pipewire", pid: 812, ratio: 0.03, value: "3%", detail: "18 MB" }
            ]
        };
    }
    readonly property var mockDisk: ({
        metric: "disk", path: "~", totalLabel: "312 GB", scanning: false, files: [],
        items: [
            { name: "Code", label: "Code", path: "~/Code", value: "120 GB", weight: 0.38, color: "#5b9cf6", isDir: true, detail: "" },
            { name: "Documents", label: "Documents", path: "~/Documents", value: "64 GB", weight: 0.2, color: "#a78bfa", isDir: true, detail: "" },
            { name: ".cache", label: ".cache", path: "~/.cache", value: "41 GB", weight: 0.13, color: "#f59e8b", isDir: true, detail: "" }
        ]
    })
    readonly property var mockNet: ({
        iface: "wlan0", downLabel: "1.2 MB/s", upLabel: "84 KB/s", downBps: 1258291, upBps: 86016, rxTotalLabel: "4.1 GB", txTotalLabel: "380 MB",
        ssid: "Home-5G", dbm: -52, signalPct: 82, band: "5 GHz", channel: "36", linkRate: "866 Mbps", localIp: "192.168.1.23", gateway: "192.168.1.1", pingMs: 14,
        interfaces: [{ name: "wlan0", kind: "wifi", ip: "192.168.1.23", up: true, speed: "866 Mbps" }, { name: "docker0", kind: "bridge", ip: "172.17.0.1", up: false, speed: "" }],
        connections: [{ app: "firefox", count: 12, proto: "tcp", remote: "140.82.112.3", ip: "140.82.112.3", name: "firefox" }, { app: "spotify", count: 3, proto: "tcp", remote: "35.186.224.25", ip: "35.186.224.25", name: "spotify" }]
    })
    readonly property var mockServices: ({
        totalMemLabel: "412 MB", activeCount: 3,
        services: [
            { name: "pipewire", unit: "pipewire.service", scope: "user", active: true, pid: 812, memLabel: "18 MB", uptime: "2h 14m", description: "Multimedia service" },
            { name: "NetworkManager", unit: "NetworkManager.service", scope: "system", active: true, pid: 701, memLabel: "24 MB", uptime: "2h 20m", description: "Network Manager" },
            { name: "docker", unit: "docker.service", scope: "system", active: false, pid: 0, memLabel: "0 MB", uptime: "", description: "Docker Application Container Engine" }
        ]
    })
    readonly property var mockCountries: ({ items: [
        { id: "fastest", label: "Fastest", target: "", isFastest: true },
        { id: "de", label: "Germany", target: "Germany", isFastest: false },
        { id: "it", label: "Italy", target: "Italy", isFastest: false },
        { id: "nl", label: "Netherlands", target: "Netherlands", isFastest: false }
    ] })
    readonly property var mockCities: ({ country: "Germany", items: [
        { id: "ber", label: "Berlin", target: "Berlin", isFastest: false },
        { id: "fra", label: "Frankfurt", target: "Frankfurt", isFastest: false }
    ] })
    readonly property var mockGroups: ({ items: [
        { id: "p2p", label: "P2P", target: "P2P", isFastest: false },
        { id: "dbl", label: "Double VPN", target: "Double_VPN", isFastest: false }
    ] })
    readonly property var mockVpnSettings: ({ available: true, technology: "nordlynx", protocol: "udp", killSwitch: true, autoConnect: false, lanDiscovery: true, threatProtectionLite: false, meshnet: false, error: "" })

    // --- Clock panel mock replies (all relative to the current time) ---
    function mockForecast(placeId, offsetSec, base) {
        const now = Math.floor(Date.now() / 1000);
        const t0 = now - now % 3600;
        const h = { t: [], temp: [], feels: [], rain: [], wind: [], humidity: [], uv: [], visibilityKm: [], code: [], isDay: [], condition: [], icon: [] };
        for (let i = 0; i < 72; i++) {
            const localHour = Math.floor(((t0 + i * 3600 + offsetSec) % 86400) / 3600);
            const day = localHour >= 7 && localHour < 17;
            const rain = Math.round(Math.max(0, 55 * Math.sin((i - 4) / 24 * 2 * Math.PI)) + 8);
            const temp = base + 4 * Math.sin((localHour - 9) / 24 * 2 * Math.PI);
            const icon = rain >= 40 ? "rain" : i < 5 ? "fog" : day ? "partly" : "clear";
            h.t.push(t0 + i * 3600);
            h.temp.push(temp);
            h.feels.push(temp - 3);
            h.rain.push(rain);
            h.wind.push(6 + 4 * Math.abs(Math.sin(i / 7)));
            h.humidity.push(85 + 10 * Math.sin(i / 9));
            h.uv.push(day ? 1.5 : 0);
            h.visibilityKm.push(i < 5 ? 0.4 : 12);
            h.code.push(0);
            h.isDay.push(day);
            h.condition.push(icon === "rain" ? "Light rain" : icon === "fog" ? "Dense fog" : icon === "partly" ? "Partly cloudy" : "Clear sky");
            h.icon.push(icon);
        }
        const midnight = Math.floor((now + offsetSec) / 86400) * 86400 - offsetSec;
        const daily = [];
        const icons = ["fog", "partly", "rain", "clear", "cloud", "partly", "snow"];
        const names = ["Dense fog", "Partly cloudy", "Light rain", "Clear sky", "Overcast", "Partly cloudy", "Light snow"];
        for (let d = 0; d < 7; d++) {
            daily.push({ t: midnight + d * 86400, code: 0, condition: names[d], icon: icons[d], min: base - 4 + d % 3, max: base + 3 + (d * 2) % 5,
                rain: d === 2 ? 70 : 10, uvMax: 2, sunrise: midnight + d * 86400 + 27400, sunset: midnight + d * 86400 + 60200 });
        }
        const cur = { temp: h.temp[0], feels: h.feels[0], humidity: 93, wind: 6, windDir: 45, pressure: 1021, uv: 1, visibilityKm: 0.4,
            code: 45, isDay: h.isDay[0], condition: h.condition[0], icon: h.icon[0] };
        return { type: "weather", place: placeId, stale: false, error: "", forecast: { place: placeId, updated: now - 120,
            timezone: "Europe/Rome", utcOffsetSeconds: offsetSec, current: cur, hourly: h, daily: daily } };
    }

    readonly property var mockPlaces: ({ type: "places", error: "", selected: "milan", places: [
        { id: "milan", name: "Milan", country: "Italy", region: "Lombardy", lat: 45.46, lon: 9.19, timezone: "Europe/Rome" },
        { id: "tokyo", name: "Tokyo", country: "Japan", region: "Tokyo", lat: 35.68, lon: 139.69, timezone: "Asia/Tokyo" },
        { id: "new-york", name: "New York", country: "United States", region: "New York", lat: 40.71, lon: -74.0, timezone: "America/New_York" }
    ] })

    // Launcher: sample app index (frecency order) and the windows open on the
    // preview desktop. Icons are theme names the gallery machine may not have,
    // so the covers show the glyph fallback.
    readonly property var mockApps: [
        { id: "com.mitchellh.ghostty", name: "Ghostty", genericName: "Terminal", icon: "", exec: "ghostty", keywords: [] },
        { id: "librewolf", name: "LibreWolf", genericName: "Web Browser", icon: "", exec: "librewolf", keywords: [] },
        { id: "dev.zed.Zed", name: "Zed", genericName: "Code Editor", icon: "", exec: "zeditor", keywords: [] },
        { id: "obsidian", name: "Obsidian", genericName: "Notes", icon: "", exec: "obsidian", keywords: [] },
        { id: "thunar", name: "Files", genericName: "File Manager", icon: "", exec: "thunar", keywords: [] },
        { id: "spotify", name: "Spotify", genericName: "Music Player", icon: "", exec: "spotify", keywords: [] },
        { id: "gimp", name: "GIMP", genericName: "Image Editor", icon: "", exec: "gimp", keywords: [] },
        { id: "pavucontrol", name: "Volume Control", genericName: "Sound Settings", icon: "", exec: "pavucontrol", keywords: [] }
    ]

    readonly property var mockWindows: [
        { id: 11, title: "lomo", appId: "com.mitchellh.ghostty", workspaceId: 1, focused: true },
        { id: 12, title: "~/Code", appId: "com.mitchellh.ghostty", workspaceId: 3, focused: false },
        { id: 13, title: "Nix Reference Manual", appId: "librewolf", workspaceId: 2, focused: false },
        { id: 14, title: "lomo", appId: "dev.zed.Zed", workspaceId: 2, focused: false }
    ]

    function mockSearch(query) {
        const q = (query || "").trim().toLowerCase();
        const results = q === "" ? mockApps : mockApps.filter(a => (a.name + " " + a.genericName).toLowerCase().indexOf(q) >= 0);
        return { type: "searchResults", query: query || "", results: results };
    }

    readonly property var mockPlaceSearch: ({ type: "placesSearch", query: "Lisb", error: "", results: [
        { name: "Lisbon", country: "Portugal", region: "Lisbon District", lat: 38.72, lon: -9.14, timezone: "Europe/Lisbon" },
        { name: "Lisburn", country: "United Kingdom", region: "Northern Ireland", lat: 54.51, lon: -6.04, timezone: "Europe/London" }
    ] })

    function mockEvents() {
        const today = NotchDates.keyOfLocal(new Date());
        const d = n => NotchDates.addDays(today, n);
        const ev = (uid, cal, title, day, s, e, extra) => Object.assign({ uid: uid, calendar: cal, title: title, location: "", allDay: false,
            start: day + "T" + s, end: day + "T" + e, utc: false, recurring: false, removable: true }, extra || {});
        return { type: "calendarEvents", error: "", calendars: [{ id: "personal", name: "Personal" }, { id: "work", name: "Work" }], events: [
            ev("a1", "work", "Team sync", d(0), "09:30", "10:30"),
            ev("a2", "personal", "Lunch with Marta", d(0), "13:00", "14:00", { location: "Navigli" }),
            ev("a3", "personal", "Climbing", d(0), "18:30", "19:30", { recurring: true, removable: false }),
            ev("a4", "personal", "Dentist", d(1), "11:00", "12:00"),
            { uid: "a5", calendar: "personal", title: "Anna's birthday", location: "", allDay: true, start: d(2), end: d(2), utc: false, recurring: true, removable: false },
            ev("a6", "work", "Release review", d(2), "15:00", "16:00")
        ] };
    }

    readonly property var mockTasks: ({ type: "tasks", error: "", calendars: [{ id: "personal", name: "Personal" }, { id: "work", name: "Work" }], tasks: [
        { uid: "t1", calendar: "personal", title: "Renew train card", due: NotchDates.addDays(NotchDates.keyOfLocal(new Date()), 2), done: false },
        { uid: "t2", calendar: "personal", title: "Reply to Anna", due: "", done: false },
        { uid: "t3", calendar: "personal", title: "Backup photos", due: "", done: true }
    ] })

    function loadClock(c) {
        c.onPlaces(mockPlaces);
        c.onWeather(mockForecast("milan", 3600, 3));
        c.onWeather(mockForecast("tokyo", 32400, 9));
        c.onWeather(mockForecast("new-york", -18000, -3));
        c.onCalendarEvents(mockEvents());
        c.onTasks(mockTasks);
    }

    // Wellbeing mock: eight weeks of hour buckets (the last two months for the
    // history) and a few focus sessions, derived from today's date.
    function wellbeingData() {
        const now = Math.floor(Date.now() / 1000);
        const apps = ["com.mitchellh.ghostty", "librewolf", "dev.zed.Zed", "org.gnome.Nautilus"];
        const buckets = [];
        const sessions = [];
        for (let d = -55; d <= 0; d++) {
            const day0 = NotchWellbeing.dayStart(now, d);
            const weekend = ((new Date(day0 * 1000).getDay() + 6) % 7) >= 5;
            for (let h = 8; h < 20; h++) {
                if (day0 + h * 3600 > now) break;
                if (weekend && h > 15) continue;
                const apps_ = {};
                for (let a = 0; a < apps.length; a++) {
                    const secs = ((d * 7 + h * 13 + a * 29) % 17 + 17) % 17 * (a === 0 ? 150 : a === 1 ? 110 : 60);
                    if (secs > 0) apps_[apps[a]] = Math.min(900, secs);
                }
                buckets.push({ start: day0 + h * 3600, apps: apps_ });
            }
            if (d >= -20 && d % 2 === 0 && day0 + 11 * 3600 < now) {
                sessions.push({ name: d % 4 === 0 ? "Review PR #42" : "Wellbeing tab", start: day0 + 10 * 3600, end: day0 + 10 * 3600 + 1500, planned: 1500, completed: true });
                sessions.push({ name: "lomo-ctl daemon", start: day0 + 15 * 3600, end: day0 + 15 * 3600 + (d % 4 === 0 ? 1080 : 2700), planned: 2700, completed: d % 4 !== 0 });
            }
        }
        sessions.reverse();
        return { buckets: buckets, sessions: sessions };
    }

    // Feed a clock panel's Wellbeing state directly (no daemon in between).
    function loadWellbeing(c) {
        const d = wellbeingData();
        const w = c.wellbeing;
        w.onWellbeingRules({ rules: w.defaultRules });
        w.onScreenTime({ buckets: d.buckets });
        w.onFocusHistory({ sessions: d.sessions });
    }


    // Gallery helpers: put a panel into a given sub-view with mock replies.
    function openVpn(c, section) {
        c.onVpnCountries(mockCountries);
        c.onVpnGroups(mockGroups);
        c.onVpnSettings(mockVpnSettings);
        c.openSubView("vpn");
        c.vpnView.selectService("nordvpn");
        if (section) c.vpnView.switchSection(section);
    }

    // A fake adapter and two fake devices: their methods only change the fake.
    function openBluetooth(c, detail) {
        c.openSubView("bluetooth");
        const device = (name, address, connected, paired) => ({
            name: name, deviceName: name, address: address, connected: connected, paired: paired, bonded: paired,
            pairing: false, blocked: false, trusted: paired, wakeAllowed: false, state: 0,
            batteryAvailable: connected, battery: 0.64,
            connect: () => {}, disconnect: () => {}, pair: () => {}, cancelPair: () => {}, forget: () => {}
        });
        c.btSubView.btAdapter = Qt.createQmlObject("import QtQuick; QtObject { property bool enabled: true; property bool discoverable: false; property bool discovering: false; property bool pairable: false }", c);
        c.btSubView.sortedDevices = [device("MX Keys", "F4:6D:04:19:AC:27", true, true), device("WH-1000XM4", "38:18:4C:07:12:9B", false, true)];
        if (detail) c.btSubView.openDetail("F4:6D:04:19:AC:27");
    }

    function openMonitor(c, metric, reply) {
        c.onSystemStats(mockStats);
        c.openMonitorSubView(metric);
        if (metric === "network") c.onNetworkDetail(reply);
        else if (metric === "services") c.onServicesDetail(reply);
        else if (reply) c.onMonitorDetail(reply);
    }

}
