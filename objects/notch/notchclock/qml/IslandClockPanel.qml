// Clock panel for the AMOLED notch.
//
// Three tabs under the shared H3 header:
//   0. TODAY      — weather hero + full month. The hero opens the Weather
//                   sub-view (24h scrub chart, metrics, 7 days; Places hangs
//                   off it), the month footer opens the Calendar sub-view
//                   (agenda, day timeline, tasks; New event hangs off it).
//   1. WELLBEING  — Focus timer (name, length, start; +1 min and Stop/Skip break
//                   while it runs). Two rows open the Focus sub-view (history,
//                   rules) and the Screen time sub-view (day, week). State and
//                   behaviour live in `IslandWellbeing.qml`.
//   2. LAUNCHER   — daemon app search as a Grid or List, Focus / New window
//                   actions on the card, and the open windows of the selected
//                   app (`IslandClockLauncher.qml`)
//
// Data comes from the daemon (`lomo-ctl daemon`): saved places and Open-Meteo
// forecasts, and local `.ics` events and tasks. `shell.qml` routes the replies
// to the `on*` handlers below. All "today" logic follows the selected place's
// UTC offset, so choosing another place changes the clock, the weather and the
// calendar's today together.
//
// Keyboard (Today): `↑/↓` move between hero and month, `←/→` move the day,
// `[`/`]` change month, `T` today, `Enter` open, `W` weather, `C` calendar,
// `P` places, `N` new event. Sub-views have their own keys (see the footer).
import QtQuick
import Quickshell
import Quickshell.Io
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: panel

    required property var theme
    property bool isOpen: false
    // fn(line): write one NDJSON command to the daemon socket.
    property var sendCommand: null

    signal closeRequested()
    signal focusRestoreRequested()

    // --- Tabs ---
    readonly property int tabToday: 0
    readonly property int tabWellbeing: 1
    readonly property int tabLauncher: 2
    readonly property var tabIcons: ["cloud", "activity", "search"]
    readonly property var tabLabels: ["Today", "Wellbeing", "Launcher"]
    property int tabIndex: tabToday
    property int tabSlideDir: 1
    property int viewSlideDir: 1
    property bool hintsExpanded: false

    // --- View stack on the Today tab ---
    // Wellbeing uses the same stack: "" → "focus", "" → "screentime".
    // "" (Today) → "weather" → "places";  "" → "calendar" → "event".
    // Today is the root (empty stack); sub-views go two levels deep at most
    // (Today > Weather > Places, Today > Calendar > New event).
    readonly property int maxViewDepth: 2
    property var viewStack: []
    readonly property string view: viewStack.length > 0 ? viewStack[viewStack.length - 1] : ""
    readonly property bool inSubView: view !== ""
    // Segments inside Weather (0 Now, 1 Hourly, 2 7 days) and Calendar
    // (0 Agenda, 1 Day, 2 Tasks).
    property int weatherSeg: 0
    property int calendarSeg: 0
    // Keyboard focus on Today: 0 hero, 1 month. It shows only after the first arrow key (`todayKeyNav`), pointer moves hide it.
    property int todayFocus: 1
    property bool todayKeyNav: false

    // --- Launcher tab (daemon `searchResults` forwarded by shell.qml) ---
    property var results: []
    property string searchQuery: ""
    // Compositor state pushed by the Island: open windows tell which apps run.
    property var windows: []
    property var workspaces: []
    signal launcherFocusRequested()
    // The Launcher view, which takes the keys while the search field is not
    // focused; the Launcher tab keeps Tab and the digits for itself.
    property var launcherHandler: null
    property var eventHandler: null
    readonly property bool capturesKeys: tabIndex === tabLauncher
    // Grid or list, remembered in the cache dir (the gallery turns this off).
    property string launcherView: "grid"
    property bool persistLauncherView: true
    readonly property string launcherPrefDir: (Quickshell.env("XDG_CACHE_HOME")
        || (Quickshell.env("HOME") + "/.cache")) + "/lomo"
    readonly property string launcherPrefPath: launcherPrefDir + "/launcher-view.json"
    // The cache dir may not exist yet on a fresh machine: create it, then save.
    Process {
        id: prefMkdir
        command: ["mkdir", "-p", panel.launcherPrefDir]
        onExited: launcherPref.setText(JSON.stringify({ view: panel.launcherView }))
    }
    FileView {
        id: launcherPref
        path: panel.launcherPrefPath
        printErrors: false
        onLoaded: {
            try {
                const v = JSON.parse(text()).view;
                if (v === "grid" || v === "list") panel.launcherView = v;
            } catch (e) {}
        }
    }
    function setLauncherView(v) {
        launcherView = v;
        if (persistLauncherView && !RuntimeMode.preview) prefMkdir.running = true;
    }

    // --- Wellbeing tab: Focus timer, rules, history, screen time ---
    readonly property alias wellbeing: wb
    IslandWellbeing {
        id: wb
        sendCommand: panel.sendCommand
        isOpen: panel.isOpen
        onNotifyRequested: (icon, app, text) => panel.notifyRequested(icon, app, text)
    }
    signal notifyRequested(string icon, string app, string text)
    signal wellbeingFocusRequested()
    // Sub-view segments (Focus: 0 History, 1 Rules; Screen time: 0 Day, 1 Week)
    // and the week shown in Screen time (0 = this week, -1 = last week, ...).
    property int focusSeg: 0
    property int screenSeg: 0
    property int screenWeekShift: 0
    // The hour chosen in Screen time (-1 = none).
    property int screenHour: -1
    // Keyboard focus on the main page: 0 timer card, 1 Focus row, 2 Screen time row.
    property int wbFocus: 0
    // Body height of the active Wellbeing sub-view, set by the view itself.
    property int wbBodyHeight: 272

    // --- Clock ---
    property real nowMs: Date.now()
    Timer {
        interval: 1000
        running: panel.isOpen
        repeat: true
        onTriggered: panel.nowMs = Date.now()
    }

    // --- Places and weather ---
    property var places: []
    property string selectedPlace: ""
    property bool placesLoaded: false
    property string placesError: ""
    // place id -> daemon `weather` reply body
    property var forecasts: ({})
    property bool weatherLoading: false
    property var searchResults: []
    property string placeQuery: ""
    property string placeSearchError: ""
    property bool placeSearching: false
    // Cursor on the hourly chart (hours from now), shared by Now and Hourly.
    property int scrubIndex: 0
    // Series on the Hourly segment: 0 temp, 1 feels, 2 rain, 3 wind.
    property int hourlySeries: 0

    readonly property var selectedPlaceData: {
        for (let i = 0; i < places.length; i++) if (places[i].id === selectedPlace) return places[i];
        return null;
    }
    readonly property var weatherBody: forecasts[selectedPlace] || null
    readonly property var forecast: weatherBody ? weatherBody.forecast : null
    readonly property int localOffsetSec: -new Date(nowMs).getTimezoneOffset() * 60
    readonly property int offsetSec: forecast ? forecast.utcOffsetSeconds : localOffsetSec
    readonly property var wall: NotchDates.placeWall(nowMs, offsetSec)
    readonly property string todayKey: NotchDates.keyOfWall(wall)
    readonly property int deltaSec: offsetSec - localOffsetSec
    readonly property string placeName: selectedPlaceData ? selectedPlaceData.name : ""
    readonly property string clockText: NotchDates.wallHhmm(wall)

    function placeWallTime(placeId, tsMs) {
        const b = forecasts[placeId];
        const off = b && b.forecast ? b.forecast.utcOffsetSeconds : localOffsetSec;
        const w = NotchDates.placeWall(tsMs, off);
        return NotchDates.wallHhmm(w);
    }

    function glyphFor(icon, isDay) {
        switch (icon) {
        case "clear": return isDay === false ? "moon" : "sun";
        case "partly": return "partly";
        case "cloud": return "cloud";
        case "fog": return "fog";
        case "drizzle":
        case "rain": return "rain";
        case "snow": return "snow";
        case "thunder": return "thunder";
        default: return "cloud";
        }
    }

    function degrees(v) {
        return Math.round(v) + "°";
    }

    // Sub-text of the hero's clock: how this place relates to local time.
    readonly property string deltaText: {
        if (deltaSec === 0) return "Local time";
        const dayDiff = NotchDates.diffDays(todayKey, NotchDates.keyOfLocal(new Date(nowMs)));
        return NotchDates.offsetLabel(deltaSec) + (dayDiff > 0 ? " · tomorrow" : dayDiff < 0 ? " · yesterday" : "");
    }

    function requestWeather(force) {
        if (!sendCommand || selectedPlace === "") return;
        weatherLoading = true;
        sendCommand(JSON.stringify({ type: "weatherGet", place: selectedPlace, force: !!force }) + "\n");
    }

    function requestPlaces() {
        if (sendCommand) sendCommand(JSON.stringify({ type: "placesGet" }) + "\n");
    }

    // Weather of every saved place (cached by the daemon), for the Places list.
    function requestAllWeather() {
        if (!sendCommand) return;
        for (let i = 0; i < places.length; i++) {
            sendCommand(JSON.stringify({ type: "weatherGet", place: places[i].id }) + "\n");
        }
    }

    function selectPlace(id) {
        if (sendCommand) sendCommand(JSON.stringify({ type: "placesSelect", id: id }) + "\n");
    }

    function removePlace(id) {
        if (sendCommand) sendCommand(JSON.stringify({ type: "placesRemove", id: id }) + "\n");
    }

    function addPlace(result) {
        if (!sendCommand) return;
        sendCommand(JSON.stringify({
            type: "placesAdd",
            name: result.name,
            country: result.country,
            region: result.region,
            lat: result.lat,
            lon: result.lon,
            timezone: result.timezone
        }) + "\n");
        placeQuery = "";
        searchResults = [];
    }

    function searchPlaces(query) {
        placeQuery = query;
        placeSearchError = "";
        if (query.trim().length < 2) {
            searchResults = [];
            placeSearching = false;
            return;
        }
        placeSearching = true;
        if (sendCommand) sendCommand(JSON.stringify({ type: "placesSearch", query: query.trim() }) + "\n");
    }

    function onPlaces(reply) {
        const previous = selectedPlace;
        places = reply.places || [];
        selectedPlace = reply.selected || "";
        placesError = reply.error || "";
        placesLoaded = true;
        if (selectedPlace !== previous) scrubIndex = 0;
        if (view === "places") requestAllWeather();
        if (selectedPlace !== "" && (selectedPlace !== previous || !forecasts[selectedPlace])) requestWeather(false);
    }

    function onPlacesSearch(reply) {
        if (reply.query.trim() !== placeQuery.trim()) return;
        searchResults = reply.results || [];
        placeSearchError = reply.error || "";
        placeSearching = false;
    }

    function onWeather(reply) {
        weatherLoading = false;
        if (!reply.place) return;
        const next = Object.assign({}, forecasts);
        next[reply.place] = reply;
        forecasts = next;
    }

    // --- Calendar ---
    property var events: []
    property var calendars: []
    property var tasks: []
    property string calendarError: ""
    property string notice: ""
    // Visible month, as months from the place's today.
    property int monthShift: 0
    property string selectedDay: ""
    // Keyboard focus rows in the Calendar sub-view lists.
    property int listFocus: 0
    // Agenda and Tasks show the row focus only after the first arrow key; pointer moves, a tab change and a new view hide it.
    property bool calendarKeyNav: false
    // Saved places show the row focus only after the first Up/Down; pointer moves, clicks and a new view hide it. Search results always show theirs.
    property bool placesKeyNav: false
    // Wellbeing's Focus and Screen time rows show the keyboard focus only after the first Up/Down; pointer moves, clicks, a tab change and a new view hide it.
    property bool wbKeyNav: false

    readonly property string anchorKey: NotchDates.addMonths(todayKey, monthShift)
    readonly property int viewYear: NotchDates.parseKey(anchorKey).y
    readonly property int viewMonth: NotchDates.parseKey(anchorKey).m0
    readonly property var monthGrid: NotchDates.monthCells(viewYear, viewMonth)
    readonly property var holidayMap: {
        const out = {};
        for (let y = viewYear - 1; y <= viewYear + 1; y++) Object.assign(out, NotchDates.holidays(y));
        return out;
    }
    readonly property var dayMarks: NotchDates.dayMarks(events, calendars)
    readonly property string activeDay: selectedDay !== "" ? selectedDay : todayKey
    readonly property var dayEvents: NotchDates.eventsOn(events, activeDay)
    readonly property string localTodayKey: NotchDates.keyOfLocal(new Date(nowMs))

    // The next event that has not ended yet, today or later. Events are in the
    // user's own zone, so this runs on local time even when the selected place
    // is elsewhere (the month and the hero clock follow the place).
    readonly property var nextEvent: {
        const nowMin = NotchDates.localMinutes(nowMs);
        for (let d = 0; d < 14; d++) {
            const k = NotchDates.addDays(localTodayKey, d);
            const day = NotchDates.eventsOn(events, k);
            for (let i = 0; i < day.length; i++) {
                const e = day[i];
                if (e.allDay) {
                    if (d === 0) continue;
                    return { event: e.event, key: k, minutes: -1, inMinutes: (d * 1440) };
                }
                if (d === 0 && e.endMin <= nowMin && e.startMin < nowMin) continue;
                return { event: e.event, key: k, minutes: e.startMin, inMinutes: d * 1440 + e.startMin - nowMin };
            }
        }
        return null;
    }

    function relativeIn(minutes) {
        if (minutes <= 0) return "now";
        if (minutes < 60) return "in " + minutes + "m";
        if (minutes < 1440) return "in " + Math.floor(minutes / 60) + "h" + (minutes % 60 ? " " + (minutes % 60) + "m" : "");
        const days = Math.round(minutes / 1440);
        return days === 1 ? "tomorrow" : "in " + days + "d";
    }

    function requestEvents() {
        if (!sendCommand) return;
        const first = monthGrid.first;
        const lastWanted = NotchDates.addDays(localTodayKey, 21);
        const last = monthGrid.last > lastWanted ? monthGrid.last : lastWanted;
        const from = first < NotchDates.addDays(localTodayKey, -1) ? first : NotchDates.addDays(localTodayKey, -1);
        sendCommand(JSON.stringify({ type: "calendarEvents", from: from, to: last }) + "\n");
    }

    function requestTasks() {
        if (sendCommand) sendCommand(JSON.stringify({ type: "tasksGet" }) + "\n");
    }

    function onCalendarEvents(reply) {
        events = reply.events || [];
        calendars = reply.calendars || [];
        calendarError = reply.error || "";
    }

    function onTasks(reply) {
        tasks = reply.tasks || [];
        if (reply.calendars && reply.calendars.length > 0) calendars = reply.calendars;
    }

    function onCalendarResult(reply) {
        if (!reply.ok) {
            notice = reply.error || "Could not save";
            return;
        }
        notice = "";
        if (reply.action === "add" || reply.action === "delete") requestEvents();
        if (reply.action === "taskAdd" || reply.action === "taskDone") requestTasks();
        if (reply.action === "add" && view === "event") popView();
    }

    function addEvent(ev) {
        if (!sendCommand) return;
        sendCommand(JSON.stringify(Object.assign({ type: "calendarAdd" }, ev)) + "\n");
    }

    function deleteEvent(uid) {
        if (sendCommand) sendCommand(JSON.stringify({ type: "calendarDelete", uid: uid }) + "\n");
    }

    function addTask(title, due) {
        if (sendCommand) sendCommand(JSON.stringify({ type: "taskAdd", title: title, due: due || "" }) + "\n");
    }

    function toggleTask(uid, done) {
        if (sendCommand) sendCommand(JSON.stringify({ type: "taskDone", uid: uid, done: done }) + "\n");
    }

    function selectDay(key) {
        selectedDay = key;
        const p = NotchDates.parseKey(key);
        const shift = (p.y * 12 + p.m0) - (NotchDates.parseKey(todayKey).y * 12 + NotchDates.parseKey(todayKey).m0);
        if (shift !== monthShift) monthShift = shift;
    }

    function stepMonth(delta) {
        monthShift += delta;
        // Keep the selection inside the visible month.
        const sel = NotchDates.addMonths(activeDay, delta);
        selectedDay = sel;
    }

    onMonthShiftChanged: requestEvents()

    // --- Navigation ---
    function pushView(name) {
        if (view === name) return;
        if (viewStack.length >= maxViewDepth) return;
        focusRestoreRequested();
        viewSlideDir = 1;
        viewStack = viewStack.concat([name]);
        listFocus = 0;
        calendarKeyNav = false;
        placesKeyNav = false;
        wbKeyNav = false;
        notice = "";
        if (name === "weather") weatherSeg = 0;
        if (name === "focus") {
            focusSeg = 0;
            wb.requestHistory();
        }
        if (name === "screentime") {
            screenSeg = 0;
            screenWeekShift = 0;
            screenHour = -1;
            wb.requestHistory();
            wb.requestScreenTime();
        }
        if (name === "calendar") {
            calendarSeg = 0;
            requestTasks();
        }
        if (name === "places") {
            requestPlaces();
            requestAllWeather();
            placeQuery = "";
            searchResults = [];
        }
    }

    function popView() {
        if (viewStack.length === 0) return;
        focusRestoreRequested();
        viewSlideDir = -1;
        viewStack = viewStack.slice(0, viewStack.length - 1);
        listFocus = 0;
        calendarKeyNav = false;
        placesKeyNav = false;
        wbKeyNav = false;
        notice = "";
    }

    function selectTab(i) {
        if (i < 0 || i >= tabIcons.length) return;
        calendarKeyNav = false;
        placesKeyNav = false;
        wbKeyNav = false;
        if (i !== tabIndex) {
            tabSlideDir = i > tabIndex ? 1 : -1;
            tabIndex = i;
        }
        if (i === tabWellbeing) {
            viewStack = [];
            wbFocus = 0;
            wb.requestHistory();
            wb.requestScreenTime();
            wellbeingFocusRequested();
        }
        if (i === tabToday && isOpen) refreshAll();
        if (i === tabLauncher) {
            searchQuery = "";
            requestSearch("");
            focusRestoreRequested();
            launcherFocusRequested();
            return;
        }
        focusRestoreRequested();
    }

    // Island opens a panel with `selectTab(0)`: start from a clean Today page.
    function resetToToday() {
        viewStack = [];
        monthShift = 0;
        selectedDay = "";
        scrubIndex = 0;
        todayFocus = 1;
        todayKeyNav = false;
        calendarKeyNav = false;
        notice = "";
    }

    function cycleTab(dir) {
        selectTab((tabIndex + dir + tabIcons.length) % tabIcons.length);
    }

    function refreshAll() {
        requestPlaces();
        requestEvents();
        requestTasks();
        if (selectedPlace !== "") requestWeather(false);
    }

    onIsOpenChanged: {
        if (isOpen) {
            nowMs = Date.now();
            resetToToday();
            if (tabIndex === tabToday) refreshAll();
            if (tabIndex === tabWellbeing) {
                wb.requestHistory();
                wb.requestScreenTime();
            }
        } else {
            hintsExpanded = false;
        }
    }

    // Keep forecasts current while the panel stays open (the daemon caches
    // for 30 minutes, so this is cheap).
    Timer {
        interval: 30 * 60 * 1000
        running: panel.isOpen
        repeat: true
        onTriggered: panel.requestWeather(false)
    }

    function onClosed() {
        hintsExpanded = false;
    }

    // --- Launcher tab helpers ---
    function requestSearch(q) {
        if (sendCommand) sendCommand(JSON.stringify({ type: "search", query: q || "" }) + "\n");
    }

    function onSearchResults(reply) {
        // A newer query is already on its way: drop this stale reply.
        if (tabIndex !== tabLauncher || (reply.query || "") !== searchQuery) return;
        results = reply.results || [];
    }

    // --- Wellbeing summaries (header, main-page rows, sizing) ---
    readonly property string wellbeingSubtitle: {
        if (wb.phase === "focus") return wb.pausedByIdle ? "Focus paused · idle" : "Focus running";
        if (wb.phase === "break") return (wb.longBreak ? "Long break" : "Short break") + " · next " + wb.sessionName;
        if (wb.awaiting === "break") return "Ready for a break";
        return "Ready to focus";
    }
    readonly property string focusSummary: {
        const n = wb.todaySessions.length;
        if (n === 0) return "No session today";
        return n + (n === 1 ? " session" : " sessions") + " · " + NotchWellbeing.span(wb.todayFocusSecs) + " today";
    }
    readonly property string screenSummary: {
        if (!wb.screenLoaded) return "Loading…";
        const d = wb.deltaVsYesterday;
        const total = NotchWellbeing.span(wb.usageToday.total);
        if (Math.abs(d) < 60) return total + " today";
        return total + " · " + (d > 0 ? "▲ " : "▼ ") + NotchWellbeing.span(Math.abs(d)) + " vs yesterday";
    }
    readonly property string screenWeekLabel: {
        const a = new Date(NotchWellbeing.weekStart(wb.nowSecs, screenWeekShift) * 1000);
        const b = new Date((NotchWellbeing.weekStart(wb.nowSecs, screenWeekShift) + 6 * 86400) * 1000);
        const mon = d => Qt.locale("en_US").monthName(d.getMonth(), Locale.ShortFormat);
        return screenWeekShift === 0 ? "this week" : mon(a) + " " + a.getDate() + "-" + (a.getMonth() === b.getMonth() ? "" : mon(b) + " ") + b.getDate();
    }
    // Timer card: setup 12 + ring 64 + 10 + field 38 + 12; running and the
    // Manual break wait have no field.
    readonly property int wellbeingCardHeight: wb.running || wb.awaiting === "break" ? 88 : 136
    readonly property int wellbeingBodyHeight: wellbeingCardHeight + 6 + 88

    // Move the keyboard focus on the main page (0 timer, 1 Focus, 2 Screen time).
    function wbMove(delta) {
        // On a row whose focus is hidden the first arrow only shows it.
        if (!wbKeyNav && wbFocus > 0) {
            wbKeyNav = true;
            return;
        }
        wbKeyNav = true;
        const next = Math.max(0, Math.min(2, wbFocus + delta));
        wbFocus = next;
        focusRestoreRequested();
        if (next === 0) wellbeingFocusRequested();
    }

    // --- Header text ---
    readonly property string headerTitle: {
        if (tabIndex === tabWellbeing) {
            if (view === "focus") return "Focus";
            if (view === "screentime") return "Screen time";
            return "Wellbeing";
        }
        if (tabIndex === tabLauncher) return "Launcher";
        if (view === "weather") return placeName || "Weather";
        if (view === "calendar") return "Calendar";
        if (view === "places") return "Places";
        if (view === "event") return "New event";
        return NotchDates.shortDate(todayKey);
    }
    readonly property string headerSubtitle: {
        if (tabIndex === tabWellbeing) {
            if (view === "focus") return focusSeg === 1 ? (wb.nextRunText !== "" ? "Next run: " + wb.nextRunText : "Rules") : focusSummary;
            if (view === "screentime") return screenSeg === 1 ? "Week · " + screenWeekLabel : "Today · " + NotchWellbeing.span(wb.usageToday.total);
            return wellbeingSubtitle;
        }
        if (tabIndex === tabLauncher) return "Type to search";
        if (view === "weather") {
            if (!forecast) return weatherLoading ? "Loading…" : "No forecast";
            return forecast.current.condition + " · updated " + placeWallTime(selectedPlace, forecast.updated * 1000);
        }
        if (view === "calendar") return NotchDates.monthNames[viewMonth] + " " + viewYear;
        if (view === "places") return "Weather · " + places.length + " saved";
        if (view === "event") return NotchDates.shortDate(activeDay);
        return placeName ? placeName + " · " + clockText : "Add a place for weather";
    }

    // --- Sizing (Island sizes the notch from these, never from implicitHeight) ---
    readonly property int heroHeight: 96
    readonly property int monthFooterHeight: 44
    readonly property int monthCardHeight: 10 + (24 + 4 + 14 + 4 + monthGrid.rows * 26) + 10 + monthFooterHeight
    readonly property int tabHeight: 26
    readonly property int folderHeight: 30
    readonly property int segmentHeight: 30
    // Weather
    readonly property int scrubCompactHeight: 10 + 42 + 4 + (6 + 40 + 8 + 12) + 6
    readonly property int scrubLargeHeight: 10 + 42 + 6 + 30 + 4 + (6 + 92 + 8 + 12) + 6
    readonly property int tilesHeight: 12 + 3 * 40 + 2 * 6 + 12
    readonly property int dayListHeight: 12 + 14 + 7 * 26 + 10
    readonly property int weatherBodyHeight: {
        if (!forecast) return 150;
        if (weatherSeg === 0) return folderHeight + scrubCompactHeight + tilesHeight;
        if (weatherSeg === 1) return folderHeight + scrubLargeHeight + 40;
        return folderHeight + dayListHeight;
    }
    // Calendar
    readonly property int agendaMaxHeight: 270
    readonly property int agendaContentHeight: {
        let total = 0;
        for (let i = 0; i < agendaDays.length; i++) total += 12 + 14 + agendaDays[i].items.length * 40 + 6 + 8;
        return agendaDays.length === 0 ? 96 : total - 8;
    }
    readonly property int tasksContentHeight: 46 + Math.max(80, 12 + tasks.length * 38 + 12)
    readonly property int timelineHeight: 12 + 12 * 20 + 12
    readonly property var dayAllDay: dayEvents.filter(e => e.allDay)
    readonly property int allDayRowHeight: dayAllDay.length > 0 ? 34 + 8 : 0
    readonly property int calendarBodyHeight: {
        if (calendarSeg === 0) return tabHeight + 8 + 46 + (notice !== "" ? 20 : 0) + Math.min(agendaMaxHeight, agendaContentHeight);
        if (calendarSeg === 1) return tabHeight + 8 + 66 + 8 + allDayRowHeight + timelineHeight;
        return tabHeight + 8 + Math.min(agendaMaxHeight, tasksContentHeight);
    }
    // Places
    readonly property int placeRows: Math.min(4, Math.max(1, places.length))
    readonly property int placesListHeight: places.length === 0 ? 96 : 12 + placeRows * 46 + (placeRows - 1) * 6 + 12
    readonly property int placesBodyHeight: placeQuery.trim().length >= 2
        ? 12 + 34 + 6 + Math.max(1, Math.min(4, searchResults.length)) * 40 + 12
        : placesListHeight + 6 + (12 + 34 + 12)
    // New event
    readonly property int eventBodyHeight: 12 + 38 + 8 + 5 * 30 + 4 * 4 + 12

    // Launcher: field, app list card (two grid rows or four list rows), windows strip.
    // The windows strip is only there when the selected app has windows.
    // Exact fit for 2 Grid rows (2*126+6=258) or 4 List rows (4*60+3*4=252).
    readonly property int launcherListHeight: launcherView === "grid" ? 258 : 252
    readonly property int launcherStripHeight: 12 + 14 + 6 + 46 + 12
    readonly property int launcherBodyHeight: 32 + 8 + (12 + launcherListHeight + 12)
        + (launcherHandler && launcherHandler.stripVisible ? 8 + launcherStripHeight : 0)

    readonly property int bodyHeight: {
        if (tabIndex === tabWellbeing) return view === "" ? wellbeingBodyHeight : wbBodyHeight;
        if (tabIndex === tabLauncher) return launcherBodyHeight;
        if (tabIndex !== tabToday) return 272;
        if (view === "weather") return weatherBodyHeight;
        if (view === "calendar") return calendarBodyHeight;
        if (view === "places") return placesBodyHeight;
        if (view === "event") return eventBodyHeight;
        return heroHeight + 8 + monthCardHeight;
    }
    readonly property int hintHeight: NotchFormat.hintFooterHeight(hintRows.length, hintsExpanded)
    // Gap above the footer plus the footer itself (shown whenever the active page has shortcuts).
    readonly property int footerHeight: hintRows.length > 0 ? 10 + hintHeight : 0

    readonly property real preferredWidth: 392
    // Vertical chrome in Island.qml: topMargin (44) + bottomMargin (22) = 66.
    // Weather is one page card (UI database entry `surfaces`): 6 of card padding above the head and below the body.
    readonly property bool pageCard: tabIndex === tabToday && view === "weather"
    readonly property real preferredHeight: 66 + NotchMetrics.panelHeaderHeight + (pageCard ? 12 : 10) + bodyHeight + footerHeight

    // Agenda: upcoming days with events, from the selected day, up to 7 days
    // that have something (the daemon window is ~3 weeks).
    readonly property var agendaDays: {
        const out = [];
        for (let d = 0; d < 21 && out.length < 7; d++) {
            const k = NotchDates.addDays(activeDay, d);
            const items = NotchDates.eventsOn(events, k);
            if (items.length > 0) out.push({ key: k, items: items });
        }
        return out;
    }
    // Flat list of agenda items for keyboard focus.
    readonly property var agendaFlat: {
        const out = [];
        for (let i = 0; i < agendaDays.length; i++)
            for (let j = 0; j < agendaDays[i].items.length; j++) out.push(agendaDays[i].items[j].event);
        return out;
    }

    // --- Keyboard footer rows (strictly per active page / segment) ---
    readonly property var hintRows: {
        if (tabIndex === tabLauncher) return [
            [{ key: "↵", label: "Focus / Open" }, { key: "⇧+↵", label: "New window" }, { key: "⇥", label: "Pick window" }],
            [{ key: "↑↓←→", label: "Move" }, { key: "⌃+G", label: "Grid / List" }, { key: "Esc", label: "Back / Close" }]
        ];
        if (tabIndex === tabWellbeing) {
            if (view === "focus") return [
                [{ key: "1-2", label: "View" }, { key: "⇥", label: "Switch" }, { key: "Esc", label: "Back" }]
            ];
            if (view === "screentime") {
                if (screenSeg === 1) return [
                    [{ key: "←→", label: "Week" }, { key: "1-2", label: "View" }, { key: "Esc", label: "Back" }]
                ];
                if (screenHour >= 0) return [
                    [{ key: "←→", label: "Hour" }, { key: "1-2", label: "View" }, { key: "Esc", label: "Clear" }]
                ];
                return [
                    [{ key: "←→", label: "Hour" }, { key: "1-2", label: "View" }, { key: "Esc", label: "Back" }]
                ];
            }
            if (wb.running) {
                const row1 = wb.phase === "break"
                    ? [{ key: "+", label: "+1 min" }, { key: "S", label: "Skip break" }, { key: "X", label: "Stop" }]
                    : [{ key: "+", label: "+1 min" }, { key: "X", label: "Stop" }];
                return [
                    row1,
                    [{ key: "↑↓", label: "Move" }, { key: "↵", label: "Open" }, { key: "Esc", label: "Close" }]
                ];
            }
            return [
                [{ key: "←→", label: "Duration" }, { key: "↵", label: "Start / Open" }],
                [{ key: "↑↓", label: "Focus / Screen time" }, { key: "Esc", label: "Close" }]
            ];
        }
        if (view === "weather") {
            if (weatherSeg === 0) return [
                [{ key: "←→", label: "Scrub" }, { key: "⇧+←→", label: "±6h" }, { key: "Home", label: "Now" }],
                [{ key: "1-3", label: "View" }, { key: "G", label: "Places" }, { key: "Esc", label: "Back" }]
            ];
            if (weatherSeg === 1) return [
                [{ key: "←→", label: "Scrub" }, { key: "↑↓", label: "Series" }, { key: "Home", label: "Now" }],
                [{ key: "1-3", label: "View" }, { key: "G", label: "Places" }, { key: "Esc", label: "Back" }]
            ];
            return [
                [{ key: "1-3", label: "View" }, { key: "G", label: "Places" }, { key: "R", label: "Refresh" }, { key: "Esc", label: "Back" }]
            ];
        }
        if (view === "calendar") {
            if (calendarSeg === 1) return [
                [{ key: "←→", label: "Day" }, { key: "T", label: "Today" }, { key: "N", label: "New" }],
                [{ key: "1-3", label: "View" }, { key: "Esc", label: "Back" }]
            ];
            if (calendarSeg === 2) return [
                [{ key: "↑↓", label: "Move" }, { key: "␣", label: "Toggle" }, { key: "⌫", label: "Delete" }],
                [{ key: "/", label: "Add task" }, { key: "1-3", label: "View" }, { key: "Esc", label: "Back" }]
            ];
            return [
                [{ key: "↑↓", label: "Move" }, { key: "N", label: "New" }, { key: "⌫", label: "Delete" }],
                [{ key: "/", label: "Quick add" }, { key: "1-3", label: "View" }, { key: "Esc", label: "Back" }]
            ];
        }
        if (view === "places") return [
            [{ key: "↑↓", label: "Move" }, { key: "↵", label: "Select" }, { key: "⌫", label: "Remove" }],
            [{ key: "/", label: "Search" }, { key: "Esc", label: "Back" }]
        ];
        if (view === "event") return [
            [{ key: "↑↓", label: "Field" }, { key: "←→", label: "Adjust" }, { key: "↵", label: "Save" }, { key: "Esc", label: "Cancel" }]
        ];
        return [
            [{ key: "↑↓", label: "Hero / month" }, { key: "←→", label: "Day" }, { key: "↵", label: "Open" }],
            [{ key: "[ ]", label: "Month" }, { key: "T", label: "Today" }, { key: "N", label: "New event" }]
        ];
    }

    // --- Keyboard ---
    function handleEscape() {
        if (tabIndex === tabLauncher && launcherHandler && launcherHandler.onEscapeNav()) return true;
        if (tabIndex === tabWellbeing && view === "screentime" && screenSeg === 0 && screenHour >= 0) {
            screenHour = -1;
            return true;
        }
        if (inSubView) {
            popView();
            return true;
        }
        return false;
    }

    // The weather cursor length: 24 hourly values on the chart.
    readonly property int scrubCount: 24

    function moveScrub(delta) {
        scrubIndex = Math.max(0, Math.min(scrubCount - 1, scrubIndex + delta));
    }

    function moveDay(delta) {
        selectDay(NotchDates.addDays(activeDay, delta));
    }

    function handleTodayKey(event) {
        const k = event.key;
        if (k === Qt.Key_W) { pushView("weather"); return true; }
        if (k === Qt.Key_C) { pushView("calendar"); return true; }
        if (k === Qt.Key_P) { pushView("places"); return true; }
        if (k === Qt.Key_N) { if (selectedDay === "") selectedDay = todayKey; pushView("event"); return true; }
        if (k === Qt.Key_T) { monthShift = 0; selectedDay = todayKey; return true; }
        if (k === Qt.Key_BracketLeft || k === Qt.Key_PageUp) { stepMonth(-1); return true; }
        if (k === Qt.Key_BracketRight || k === Qt.Key_PageDown) { stepMonth(1); return true; }
        // The first arrow only shows where the focus is.
        const arrow = k === Qt.Key_Up || k === Qt.Key_Down || k === Qt.Key_Left || k === Qt.Key_Right;
        if (arrow && !todayKeyNav) {
            todayKeyNav = true;
            return true;
        }
        if (k === Qt.Key_Up) {
            // From the first week of the month, step up into the hero.
            if (todayFocus === 1 && NotchDates.diffDays(activeDay, monthGrid.first) < 7) todayFocus = 0;
            else if (todayFocus === 1) moveDay(-7);
            return true;
        }
        if (k === Qt.Key_Down) {
            if (todayFocus === 0) todayFocus = 1;
            else moveDay(7);
            return true;
        }
        if (k === Qt.Key_Left) { if (todayFocus === 1) moveDay(-1); return true; }
        if (k === Qt.Key_Right) { if (todayFocus === 1) moveDay(1); return true; }
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            if (todayFocus === 0) pushView("weather");
            else pushView("calendar");
            return true;
        }
        return false;
    }

    function handleWeatherKey(event) {
        const k = event.key;
        const big = (event.modifiers & Qt.ShiftModifier) ? 6 : 1;
        if (k === Qt.Key_Left) { moveScrub(-big); return true; }
        if (k === Qt.Key_Right) { moveScrub(big); return true; }
        if (weatherSeg === 1 && (k === Qt.Key_Up || k === Qt.Key_Down)) {
            hourlySeries = (hourlySeries + (k === Qt.Key_Down ? 1 : 3)) % 4;
            return true;
        }
        if (k === Qt.Key_Home) { scrubIndex = 0; return true; }
        if (k === Qt.Key_G) { pushView("places"); return true; }
        if (k === Qt.Key_Tab || k === Qt.Key_Backtab) {
            const dir = (event.modifiers & Qt.ShiftModifier) || k === Qt.Key_Backtab ? -1 : 1;
            weatherSeg = (weatherSeg + dir + 3) % 3;
            return true;
        }
        if (k >= Qt.Key_1 && k <= Qt.Key_3) { weatherSeg = k - Qt.Key_1; return true; }
        if (k === Qt.Key_R) { requestWeather(true); return true; }
        return false;
    }

    function handleCalendarKey(event) {
        const k = event.key;
        if (k === Qt.Key_Tab || k === Qt.Key_Backtab) {
            const dir = (event.modifiers & Qt.ShiftModifier) || k === Qt.Key_Backtab ? -1 : 1;
            calendarSeg = (calendarSeg + dir + 3) % 3;
            listFocus = 0;
            calendarKeyNav = false;
            return true;
        }
        if (k >= Qt.Key_1 && k <= Qt.Key_3) { calendarSeg = k - Qt.Key_1; listFocus = 0; calendarKeyNav = false; return true; }
        if (k === Qt.Key_N) {
            if (selectedDay === "") selectedDay = todayKey;
            if (calendarSeg === 2) return false;
            pushView("event");
            return true;
        }
        if (k === Qt.Key_T) { monthShift = 0; selectedDay = todayKey; return true; }
        if (k === Qt.Key_Slash && calendarSeg !== 1) { quickAddFocusRequested(); return true; }
        if (calendarSeg === 1) {
            if (k === Qt.Key_Left) { moveDay(-1); return true; }
            if (k === Qt.Key_Right) { moveDay(1); return true; }
            return false;
        }
        const count = calendarSeg === 0 ? agendaFlat.length : tasks.length;
        // The first arrow only shows where the focus is; until then no key acts on a row.
        if ((k === Qt.Key_Down || k === Qt.Key_Up) && !calendarKeyNav) {
            calendarKeyNav = true;
            return true;
        }
        if (k === Qt.Key_Down && count > 0) { listFocus = Math.min(count - 1, listFocus + 1); return true; }
        if (k === Qt.Key_Up && count > 0) { listFocus = Math.max(0, listFocus - 1); return true; }
        if (!calendarKeyNav) return false;
        if (calendarSeg === 0 && (k === Qt.Key_Delete || k === Qt.Key_Backspace)) {
            const e = agendaFlat[listFocus];
            if (e && e.removable) deleteEvent(e.uid);
            return true;
        }
        if (calendarSeg === 2) {
            const t = tasks[listFocus];
            if (t && (k === Qt.Key_Space || k === Qt.Key_Return || k === Qt.Key_Enter)) { toggleTask(t.uid, !t.done); return true; }
            if (t && (k === Qt.Key_Delete || k === Qt.Key_Backspace)) { deleteEvent(t.uid); requestTasks(); return true; }
        }
        return false;
    }

    function handlePlacesKey(event) {
        const k = event.key;
        const searching = placeQuery.trim().length >= 2;
        const count = searching ? searchResults.length : places.length;
        // The first arrow only shows where the saved-place focus is (results keep theirs).
        if ((k === Qt.Key_Down || k === Qt.Key_Up) && !searching && !placesKeyNav) {
            placesKeyNav = true;
            return true;
        }
        if (k === Qt.Key_Down && count > 0) { listFocus = Math.min(count - 1, listFocus + 1); return true; }
        if (k === Qt.Key_Up && count > 0) { listFocus = Math.max(0, listFocus - 1); return true; }
        if (k === Qt.Key_Slash) { placesSearchFocusRequested(); return true; }
        if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
            if (searching) { if (searchResults[listFocus]) addPlace(searchResults[listFocus]); }
            else if (placesKeyNav && places[listFocus]) selectPlace(places[listFocus].id);
            return true;
        }
        if ((k === Qt.Key_Delete || k === Qt.Key_Backspace) && !searching && placesKeyNav && places[listFocus]) {
            removePlace(places[listFocus].id);
            listFocus = Math.max(0, listFocus - 1);
            return true;
        }
        return false;
    }

    function handleWellbeingKey(event) {
        const k = event.key;
        if (view === "") {
            if (k === Qt.Key_Down) { wbMove(1); return true; }
            if (k === Qt.Key_Up) { wbMove(-1); return true; }
            if (wbFocus === 0 && !wb.running && wb.awaiting !== "break" && (k === Qt.Key_Left || k === Qt.Key_Right)) {
                const presets = [15, 25, 45, 60];
                let idx = presets.indexOf(wb.draftMinutes);
                if (idx < 0) idx = 1;
                idx = Math.max(0, Math.min(presets.length - 1, idx + (k === Qt.Key_Right ? 1 : -1)));
                wb.draftMinutes = presets[idx];
                return true;
            }
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
                if (wbFocus > 0) {
                    // A hidden focus acts on no row.
                    if (wbKeyNav) pushView(wbFocus === 1 ? "focus" : "screentime");
                }
                else if (wb.awaiting !== "") wb.startAwaited();
                else if (!wb.running) wb.startFocus();
                return true;
            }
            if (k === Qt.Key_Plus || k === Qt.Key_Equal) { wb.addMinute(); return true; }
            if (k === Qt.Key_S) { wb.skipBreak(); return true; }
            if (k === Qt.Key_X) { wb.stopFocus(); return true; }
            if (k === Qt.Key_F) { pushView("focus"); return true; }
            if (k === Qt.Key_T) { pushView("screentime"); return true; }
            return false;
        }
        const isTab = k === Qt.Key_Tab || k === Qt.Key_Backtab;
        if (view === "focus") {
            if (isTab || k === Qt.Key_1 || k === Qt.Key_2) {
                focusSeg = isTab ? (focusSeg + 1) % 2 : k - Qt.Key_1;
                return true;
            }
        }
        if (view === "screentime") {
            if (isTab || k === Qt.Key_1 || k === Qt.Key_2) {
                screenSeg = isTab ? (screenSeg + 1) % 2 : k - Qt.Key_1;
                return true;
            }
            if (screenSeg === 1 && k === Qt.Key_Left) { screenWeekShift = Math.max(-7, screenWeekShift - 1); return true; }
            if (screenSeg === 1 && k === Qt.Key_Right) { screenWeekShift = Math.min(0, screenWeekShift + 1); return true; }
            // Day: the first press lands on the current hour, later ones move up to it.
            if (screenSeg === 0 && (k === Qt.Key_Left || k === Qt.Key_Right)) {
                screenHour = screenHour < 0 ? wb.nowHour
                    : Math.max(0, Math.min(Math.max(screenHour, wb.nowHour), screenHour + (k === Qt.Key_Right ? 1 : -1)));
                return true;
            }
        }
        return false;
    }

    signal placesSearchFocusRequested()
    signal quickAddFocusRequested()

    function handleKeyPressed(event) {
        const k = event.key;
        if ((k === Qt.Key_Question || event.text === "?") && !event.isAutoRepeat) {
            hintsExpanded = !hintsExpanded;
            return true;
        }
        if (tabIndex === tabWellbeing) return handleWellbeingKey(event);
        if (tabIndex === tabLauncher) {
            if (!launcherHandler) return false;
            launcherHandler.onKey(event);
            return event.accepted;
        }
        if (tabIndex !== tabToday) return false;
        if (view === "") return handleTodayKey(event);
        if (view === "weather") return handleWeatherKey(event);
        if (view === "calendar") return handleCalendarKey(event);
        if (view === "places") return handlePlacesKey(event);
        if (view === "event") return eventHandler ? eventHandler.onKey(event) : false;
        return false;
    }

    // ----------------------------------------------------------------
    Rectangle {
        visible: panel.pageCard
        width: parent.width
        height: body.height + NotchMetrics.panelHeaderHeight + 12
        radius: 12
        color: panel.theme.softCard
    }

    Column {
        anchors.fill: parent
        topPadding: panel.pageCard ? 6 : 0
        spacing: panel.pageCard ? 0 : 10

        UiPanelHeader {
            visible: panel.pageCard
            x: 6
            width: parent.width - 12
            theme: panel.theme
            title: panel.headerTitle
            subtitle: panel.headerSubtitle
            showBack: true
            onBackClicked: panel.popView()
        }

        NotchPanelHeader {
            visible: !panel.pageCard
            width: parent.width
            theme: panel.theme
            title: panel.headerTitle
            subtitle: panel.headerSubtitle
            showBack: panel.inSubView
            tabIcons: panel.inSubView ? [] : panel.tabIcons
            tabLabels: panel.inSubView ? [] : panel.tabLabels
            currentIndex: panel.tabIndex
            onBackClicked: panel.popView()
            onCloseClicked: panel.closeRequested()
            onTabSelected: idx => panel.selectTab(idx)
        }

        Item {
            id: body
            readonly property var ownerPanel: panel
            x: panel.pageCard ? 6 : 0
            width: parent.width - 2 * x
            height: panel.bodyHeight
            clip: true

            // =================================================================
            // TAB 0: TODAY and its sub-views (weather, calendar, places, event)
            // =================================================================
            NotchViewPane {
                id: todayPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabToday && panel.view === ""
                slideDirection: panel.viewSlideDir
                Loader {
                    anchors.fill: parent
                    active: (panel.isOpen && todayPane.active) || todayPane.visible
                    sourceComponent: IslandClockToday {
                        anchors.fill: parent
                        panel: body.ownerPanel
                    }
                }
            }

            NotchViewPane {
                id: weatherPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabToday && panel.view === "weather"
                slideDirection: panel.viewSlideDir
                Loader {
                    anchors.fill: parent
                    active: (panel.isOpen && weatherPane.active) || weatherPane.visible
                    sourceComponent: IslandClockWeather {
                        anchors.fill: parent
                        panel: body.ownerPanel
                    }
                }
            }

            NotchViewPane {
                id: calendarPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabToday && panel.view === "calendar"
                slideDirection: panel.viewSlideDir
                Loader {
                    anchors.fill: parent
                    active: (panel.isOpen && calendarPane.active) || calendarPane.visible
                    sourceComponent: IslandClockCalendar {
                        anchors.fill: parent
                        panel: body.ownerPanel
                    }
                }
            }

            NotchViewPane {
                id: placesPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabToday && panel.view === "places"
                slideDirection: panel.viewSlideDir
                Loader {
                    anchors.fill: parent
                    active: (panel.isOpen && placesPane.active) || placesPane.visible
                    sourceComponent: IslandClockPlaces {
                        anchors.fill: parent
                        panel: body.ownerPanel
                    }
                }
            }

            NotchViewPane {
                id: eventPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabToday && panel.view === "event"
                slideDirection: panel.viewSlideDir
                Loader {
                    anchors.fill: parent
                    active: (panel.isOpen && eventPane.active) || eventPane.visible
                    sourceComponent: IslandClockEvent {
                        anchors.fill: parent
                        panel: body.ownerPanel
                    }
                }
            }


            // =================================================================
            // TAB 1: WELLBEING (Focus timer main page; Focus and Screen time
            // sub-views)
            // =================================================================
            NotchViewPane {
                id: wellbeingPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabWellbeing && panel.view === ""
                slideDirection: panel.tabIndex === panel.tabWellbeing && panel.view === "" && panel.viewSlideDir < 0 ? panel.viewSlideDir : panel.tabSlideDir
                Loader {
                    anchors.fill: parent
                    active: (panel.isOpen && wellbeingPane.active) || wellbeingPane.visible
                    sourceComponent: IslandClockWellbeing {
                        anchors.fill: parent
                        panel: body.ownerPanel
                    }
                }
            }

            NotchViewPane {
                id: focusPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabWellbeing && panel.view === "focus"
                slideDirection: panel.viewSlideDir
                Loader {
                    anchors.fill: parent
                    active: (panel.isOpen && focusPane.active) || focusPane.visible
                    sourceComponent: IslandClockFocus {
                        anchors.fill: parent
                        panel: body.ownerPanel
                    }
                }
            }

            NotchViewPane {
                id: screenTimePane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabWellbeing && panel.view === "screentime"
                slideDirection: panel.viewSlideDir
                Loader {
                    anchors.fill: parent
                    active: (panel.isOpen && screenTimePane.active) || screenTimePane.visible
                    sourceComponent: IslandClockScreenTime {
                        anchors.fill: parent
                        panel: body.ownerPanel
                    }
                }
            }

            // =================================================================
            // TAB 3: LAUNCHER (search, Grid / List, window strip)
            // =================================================================
            NotchViewPane {
                id: launcherPane
                anchors.fill: parent
                active: panel.tabIndex === panel.tabLauncher
                slideDirection: panel.tabSlideDir
                Loader {
                    anchors.fill: parent
                    active: (panel.isOpen && launcherPane.active) || launcherPane.visible
                    sourceComponent: IslandClockLauncher {
                        anchors.fill: parent
                        panel: body.ownerPanel
                    }
                }
            }
        }

        // Under the page card: its 6 of padding and the 10 before the footer.
        Item {
            visible: panel.pageCard
            width: 1
            height: 16
        }

        NotchHintFooter {
            visible: panel.hintRows.length > 0
            width: parent.width
            theme: panel.theme
            expanded: panel.hintsExpanded
            rows: panel.hintRows
            onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
        }
    }
}
