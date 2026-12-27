// Mock `lomo-ctl daemon` for the UI kit gallery: answers the commands the
// notch panels send with sample data kept in memory, so the real Island is
// interactive (pick a place, add an event, run a focus, change the rules...)
// without touching the system. Replies go through `DaemonRoutes`, the same
// table the live shell uses. The Theme panel's apply switches the gallery's
// palette instead of the desktop's.
import QtQuick
import "../../notch/qml"

QtObject {
    id: daemon

    // The Island the replies are routed to.
    property var island: null
    // Panel list for `themeList` (the gallery loads it with `lomo-ctl theme list`).
    property var palettes: []
    // The palette list arrives after the page opens: tell the Theme panel.
    onPalettesChanged: if (island) reply({ type: "themeList", palettes: palettes })

    // How the clock panel's data looks: "normal", "noPlaces", "offline", "noSessions" or "noScreenTime".
    property string scenario: "normal"

    // Replies are delivered on the next turn, like a socket would.
    function reply(obj) {
        Qt.callLater(() => { if (daemon.island) DaemonRoutes.routeIsland(obj, daemon.island); });
    }

    // ---- In-memory state ----
    property var places: UiKitMocks.mockPlaces.places
    property string selected: "milan"
    property var events: UiKitMocks.mockEvents().events
    property var tasks: UiKitMocks.mockTasks.tasks
    property var rules: null
    readonly property var wellbeing: UiKitMocks.wellbeingData()
    property var sessions: wellbeing.sessions
    property int uid: 100

    readonly property var offsets: ({ "milan": [3600, 3], "tokyo": [32400, 9], "new-york": [-18000, -3] })

    function placesReply() {
        return { type: "places", error: "", selected: scenario === "noPlaces" ? "" : selected, places: scenario === "noPlaces" ? [] : places };
    }

    function weatherReply(id) {
        if (scenario === "offline") return { type: "weather", place: id, stale: false, error: "Could not resolve host: api.open-meteo.com", forecast: null };
        const o = offsets[id] || [3600, 5];
        return UiKitMocks.mockForecast(id, o[0], o[1]);
    }

    function calendars() {
        return [{ id: "personal", name: "Personal" }, { id: "work", name: "Work" }];
    }

    function result(action, ok, uidValue) {
        reply({ type: "calendarResult", action: action, ok: ok, error: ok ? "" : "Could not save", uid: uidValue || "" });
    }

    function addEvent(c) {
        const id = "n" + (++uid);
        events = events.concat([{ uid: id, calendar: c.calendar || "personal", title: c.title, location: "", allDay: !!c.allDay,
            start: c.allDay ? c.date : c.date + "T" + c.start, end: c.allDay ? c.date : c.date + "T" + (c.end || c.start),
            utc: false, recurring: false, removable: true }]);
        result("add", true, id);
    }

    // Handle one NDJSON command line from a panel.
    function send(line) {
        let c;
        try { c = JSON.parse(line); } catch (e) { return; }
        switch (c.type) {
        // Clock: places, weather, calendar, tasks.
        case "search": reply(UiKitMocks.mockSearch(c.query)); break;
        case "placesGet": reply(placesReply()); break;
        case "placesSelect": selected = c.id; reply(placesReply()); break;
        case "placesRemove":
            places = places.filter(p => p.id !== c.id);
            if (selected === c.id && places.length > 0) selected = places[0].id;
            reply(placesReply());
            break;
        case "placesAdd":
            places = places.concat([{ id: c.name.toLowerCase().replace(/\s+/g, "-"), name: c.name, country: c.country || "", region: c.region || "",
                lat: c.lat, lon: c.lon, timezone: c.timezone || "" }]);
            reply(placesReply());
            break;
        case "placesSearch": reply(Object.assign({}, UiKitMocks.mockPlaceSearch, { query: c.query })); break;
        case "weatherGet": reply(weatherReply(c.place || selected)); break;
        case "calendarEvents": reply({ type: "calendarEvents", error: "", calendars: calendars(), events: events }); break;
        case "calendarAdd": addEvent(c); break;
        case "calendarDelete": events = events.filter(e => e.uid !== c.uid); result("delete", true, c.uid); break;
        case "tasksGet": reply({ type: "tasks", error: "", calendars: calendars(), tasks: tasks }); break;
        case "taskAdd":
            tasks = tasks.concat([{ uid: "t" + (++uid), calendar: "personal", title: c.title, due: c.due || "", done: false }]);
            result("taskAdd", true);
            break;
        case "taskDone": tasks = tasks.map(t => t.uid === c.uid ? Object.assign({}, t, { done: c.done }) : t); result("taskDone", true, c.uid); break;
        // Wellbeing.
        case "focusLog":
            sessions = [{ name: c.name, start: c.start, end: c.end, planned: c.planned, completed: c.completed, active: c.active }].concat(sessions);
            reply({ type: "focusLogged", ok: true, error: "" });
            break;
        case "focusHistory": reply({ type: "focusHistory", from: c.from, to: c.to, sessions: scenario === "noSessions" ? [] : sessions }); break;
        case "screenTimeGet": reply({ type: "screenTime", from: c.from, to: c.to, idle: false, buckets: scenario === "noScreenTime" ? [] : wellbeing.buckets }); break;
        case "wellbeingRulesGet":
        case "wellbeingRulesSet":
            if (c.type === "wellbeingRulesSet") rules = c.rules;
            reply({ type: "wellbeingRules", ok: true, error: "", rules: rules || daemon.island.clockPanel.wellbeing.defaultRules });
            break;
        // Theme panel: apply switches the gallery palette.
        case "themeList": reply({ type: "themeList", palettes: palettes }); break;
        case "themeApply": UiKitState.paletteName = c.palette; UiKitState.light = c.mode === "light"; break;
        // Display and brightness.
        case "displayStateGet": reply({ type: "displayState", nightMode: false, kelvin: 4500, gamma: 100, scheduleAuto: false, startTime: "21:00", endTime: "06:30", paperMode: false, paperStyle: "warm", paperStrength: 0.4 }); break;
        case "brightnessGet": reply({ type: "brightness", available: true, percent: 70 }); break;
        // Control Center and Monitor.
        case "vpnStatus": reply({ type: "vpnStatus", available: true, connected: false }); break;
        case "vpnCountries": reply(Object.assign({ type: "vpnCountries" }, UiKitMocks.mockCountries)); break;
        case "vpnCities": reply(Object.assign({ type: "vpnCities" }, UiKitMocks.mockCities)); break;
        case "vpnGroups": reply(Object.assign({ type: "vpnGroups" }, UiKitMocks.mockGroups)); break;
        case "vpnSettings": reply(Object.assign({ type: "vpnSettings" }, UiKitMocks.mockVpnSettings)); break;
        case "systemStats": reply(Object.assign({ type: "systemStats" }, UiKitMocks.mockStats)); break;
        case "monitorDetail": reply(Object.assign({ type: "monitorDetail" }, c.metric === "disk" ? UiKitMocks.mockDisk : UiKitMocks.mockProc(c.metric))); break;
        case "networkDetail": reply(Object.assign({ type: "networkDetail" }, UiKitMocks.mockNet)); break;
        case "servicesDetail": reply(Object.assign({ type: "servicesDetail" }, UiKitMocks.mockServices)); break;
        // Everything else (idle reports, launcher, focus actions...) is ignored.
        }
    }
}
