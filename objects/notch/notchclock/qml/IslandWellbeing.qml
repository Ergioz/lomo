// State and behaviour of the Wellbeing tab (no visuals): the Focus timer, the
// Focus rules, the session history and the screen-time data.
//
// The timer lives here, not in the views, so it keeps running when the panel
// is closed. Sessions are logged by the daemon (`focusLog`) when they end; the
// rules are stored by the daemon (`wellbeingRulesSet`) and applied here:
// mute notifications while focusing, pause when idle, look-away reminders,
// Auto/Manual break and focus starts, and the daily schedule. Screen time is
// recorded by the daemon from the compositor's focused window; this file only
// reports when the user is idle (`wellbeingIdle`) and asks for the data.
import QtQuick
import Quickshell.Wayland
import "../../../uikit/qml"

Item {
    id: wb

    // fn(line): write one NDJSON command to the daemon socket.
    property var sendCommand: null
    property bool isOpen: false

    // The notch shows a short notice (timer end, look-away reminder).
    signal notifyRequested(string icon, string app, string text)

    // ---- Rules (mirrors lomo-ctl `Rules`) ----
    readonly property var defaultRules: ({
        focusMinutes: 25, breakMinutes: 5, longBreakMinutes: 20, longBreakEvery: 4,
        muteNotifications: true, pauseWhenIdle: true, idleMinutes: 2, lookAway: false,
        autoStartBreak: true, autoStartFocus: false,
        schedule: { enabled: false, minuteOfDay: 540, days: [true, true, true, true, true, false, false], name: "", minutes: 25 }
    })
    property var rules: defaultRules

    function setRule(key, value) {
        const next = JSON.parse(JSON.stringify(rules));
        next[key] = value;
        saveRules(next);
    }

    function setSchedule(key, value) {
        const next = JSON.parse(JSON.stringify(rules));
        next.schedule[key] = value;
        saveRules(next);
    }

    function saveRules(next) {
        rules = next;
        if (sendCommand) sendCommand(JSON.stringify({ type: "wellbeingRulesSet", rules: next }) + "\n");
    }

    function onWellbeingRules(reply) {
        if (reply.rules) rules = reply.rules;
        if (!running && draftMinutes === 0) draftMinutes = rules.focusMinutes;
    }

    // ---- Timer ----
    // phase: "idle" | "focus" | "break". `awaiting` is "break" or "focus" when
    // a timer ended and the rules say Manual: the page offers a start button.
    property string phase: "idle"
    property string awaiting: ""
    readonly property bool running: phase !== "idle"
    property int remaining: 0
    property int phaseTotal: 0
    property string sessionName: ""
    property real sessionStart: 0
    property int sessionPlanned: 0
    property int cycleDone: 0
    property bool longBreak: false
    // Setup draft on the idle page.
    property string draftName: ""
    property int draftMinutes: 25
    property bool pausedByIdle: false
    property int lookAwayAcc: 0
    // Seconds the timer was paused for idleness in this session, and when the
    // pause in progress began (0 = not paused).
    property int pausedSecs: 0
    property real pauseStartedAt: 0

    readonly property bool muting: phase === "focus" && rules.muteNotifications
    readonly property real fraction: phaseTotal > 0 ? Math.max(0, Math.min(1, remaining / phaseTotal)) : 1
    readonly property bool canStart: draftName.trim() !== ""
    readonly property int cycleLength: rules.longBreakEvery
    // Dots filled in the current cycle.
    readonly property int dotsDone: cycleDone % cycleLength
    readonly property bool nextBreakLong: cycleDone > 0 && cycleDone % cycleLength === 0

    function unixNow() {
        return Math.floor(Date.now() / 1000);
    }

    function begin(name, minutes) {
        sessionName = name;
        sessionStart = unixNow();
        phase = "focus";
        awaiting = "";
        longBreak = false;
        phaseTotal = minutes * 60;
        sessionPlanned = phaseTotal;
        remaining = phaseTotal;
        lookAwayAcc = 0;
        pausedSecs = 0;
        pauseStartedAt = 0;
    }

    // Start from the setup page: needs a name.
    function startFocus() {
        if (!canStart) return false;
        if (draftMinutes <= 0) draftMinutes = rules.focusMinutes;
        begin(draftName.trim(), draftMinutes);
        return true;
    }

    function addMinute() {
        if (!running) return;
        remaining += 60;
        phaseTotal += 60;
        if (phase === "focus") sessionPlanned += 60;
    }

    // Sessions shorter than this are not worth a history entry.
    readonly property int minLoggedSecs: 20

    function logSession(completed) {
        const end = unixNow();
        if (!sendCommand || end - sessionStart < minLoggedSecs) return;
        // Time the timer sat paused for idleness (a pause in progress too).
        const ongoing = pauseStartedAt > 0 ? end - pauseStartedAt : 0;
        const active = Math.max(0, end - Math.floor(sessionStart) - pausedSecs - ongoing);
        sendCommand(JSON.stringify({
            type: "focusLog", name: sessionName, start: Math.floor(sessionStart),
            end: end, planned: sessionPlanned, completed: completed, active: active
        }) + "\n");
    }

    // The Stop action: the session is kept in the history as stopped early.
    function stopFocus() {
        if (phase !== "focus") return;
        if (unixNow() - sessionStart < minLoggedSecs) notifyRequested("close", "FOCUS", "Stopped before 20 s: not saved to the history");
        logSession(false);
        draftName = sessionName;
        draftMinutes = Math.round(sessionPlanned / 60);
        phase = "idle";
        awaiting = "";
    }

    function beginBreak() {
        longBreak = nextBreakLong;
        phase = "break";
        awaiting = "";
        phaseTotal = (longBreak ? rules.longBreakMinutes : rules.breakMinutes) * 60;
        remaining = phaseTotal;
    }

    function finishFocus() {
        logSession(true);
        cycleDone += 1;
        notifyRequested("check", "FOCUS", "Session complete · " + sessionName);
        if (rules.autoStartBreak) {
            beginBreak();
        } else {
            phase = "idle";
            awaiting = "break";
        }
    }

    function finishBreak() {
        if (longBreak) cycleDone = 0;
        notifyRequested("play", "BREAK", "Break over · " + sessionName);
        if (rules.autoStartFocus) {
            begin(sessionName, rules.focusMinutes);
        } else {
            phase = "idle";
            awaiting = "focus";
            draftName = sessionName;
            draftMinutes = rules.focusMinutes;
        }
    }

    // The Skip break action (also used to start the next focus right away).
    function skipBreak() {
        if (phase !== "break") return;
        if (longBreak) cycleDone = 0;
        if (rules.autoStartFocus) {
            begin(sessionName, rules.focusMinutes);
        } else {
            phase = "idle";
            awaiting = "focus";
            draftName = sessionName;
            draftMinutes = rules.focusMinutes;
        }
    }

    // Manual starts after a timer ended.
    function startAwaited() {
        if (awaiting === "break") beginBreak();
        else if (awaiting === "focus") begin(draftName.trim() !== "" ? draftName.trim() : sessionName, draftMinutes > 0 ? draftMinutes : rules.focusMinutes);
    }

    function setDraftMinutes(m) {
        draftMinutes = m;
    }

    // Skip a break that is waiting for a Manual start.
    function skipAwaitedBreak() {
        if (awaiting !== "break") return;
        if (nextBreakLong) cycleDone = 0;
        awaiting = "focus";
        draftName = sessionName;
        draftMinutes = rules.focusMinutes;
    }

    Timer {
        interval: 1000
        running: wb.running && !wb.pausedByIdle
        repeat: true
        onTriggered: {
            if (wb.phase === "focus") {
                wb.lookAwayAcc += 1;
                if (wb.rules.lookAway && wb.lookAwayAcc >= 20 * 60) {
                    wb.lookAwayAcc = 0;
                    wb.notifyRequested("sun", "LOOK AWAY", "Look 20 ft away for 20 seconds");
                }
            }
            if (wb.remaining > 1) {
                wb.remaining -= 1;
                return;
            }
            wb.remaining = 0;
            if (wb.phase === "focus") wb.finishFocus();
            else wb.finishBreak();
        }
    }

    // ---- Idle: pause the timer, and tell the daemon for screen time ----
    IdleMonitor {
        enabled: !RuntimeMode.preview && wb.rules.pauseWhenIdle && wb.phase === "focus"
        timeout: wb.rules.idleMinutes * 60
        onIsIdleChanged: wb.pausedByIdle = isIdle
    }

    onPhaseChanged: if (phase !== "focus") pausedByIdle = false

    // The idle monitor fires only after `idleMinutes` without input, so that
    // wait was already counted down: give it back and count it as paused, so
    // the history shows the time the timer really ran.
    onPausedByIdleChanged: {
        if (pausedByIdle) {
            const back = rules.idleMinutes * 60;
            remaining = Math.min(phaseTotal, remaining + back);
            pausedSecs += back;
            pauseStartedAt = unixNow();
        } else if (pauseStartedAt > 0) {
            pausedSecs += unixNow() - pauseStartedAt;
            pauseStartedAt = 0;
        }
    }

    // ---- Do not disturb: notifications are held and summarised at the end ----
    property int heldCount: 0
    property string heldText: ""

    function hold(app, text) {
        heldCount += 1;
        heldText = (app !== "" ? app + ": " : "") + text;
    }

    onMutingChanged: if (!muting && heldCount > 0) heldFlush.restart()

    // After the "session complete" notice, so one does not hide the other.
    Timer {
        id: heldFlush
        interval: 5200
        onTriggered: {
            if (wb.muting || wb.heldCount === 0) return;
            wb.notifyRequested("notifications", "HELD WHILE FOCUSING · " + wb.heldCount, wb.heldText);
            wb.heldCount = 0;
            wb.heldText = "";
        }
    }

    IdleMonitor {
        enabled: !RuntimeMode.preview && wb.sendCommand !== null
        timeout: 60
        onIsIdleChanged: {
            if (wb.sendCommand) wb.sendCommand(JSON.stringify({ type: "wellbeingIdle", idle: isIdle, backdate: 60 }) + "\n");
        }
    }

    // ---- Schedule: start a focus at the chosen time on the chosen days ----
    property string lastScheduleRun: ""

    // Whether `d` falls in the schedule's start window (5 min after the time).
    function inScheduleWindow(d) {
        const s = rules.schedule;
        if (!s.enabled) return false;
        const weekday = (d.getDay() + 6) % 7;
        if (!s.days[weekday]) return false;
        const minutes = d.getHours() * 60 + d.getMinutes();
        return minutes >= s.minuteOfDay && minutes < s.minuteOfDay + 5;
    }

    Timer {
        interval: 20000
        running: wb.rules.schedule.enabled
        repeat: true
        onTriggered: {
            const d = new Date();
            const key = d.toDateString() + "@" + wb.rules.schedule.minuteOfDay;
            if (key === wb.lastScheduleRun || !wb.inScheduleWindow(d)) return;
            wb.lastScheduleRun = key;
            if (wb.phase !== "idle" || wb.awaiting !== "") {
                wb.notifyRequested("calendar", "FOCUS SCHEDULE", "Skipped: a timer is already running");
                return;
            }
            const s = wb.rules.schedule;
            wb.begin(s.name !== "" ? s.name : "Focus", s.minutes);
        }
    }

    // Next scheduled run as text, "" when the schedule is off.
    readonly property string nextRunText: {
        const s = rules.schedule;
        if (!s.enabled) return "";
        // Reads `nowSecs` so the line moves on once the time has passed.
        const now = new Date(nowSecs * 1000);
        for (let add = 0; add < 8; add++) {
            const d = new Date(now.getFullYear(), now.getMonth(), now.getDate() + add, 0, s.minuteOfDay);
            if (!s.days[(d.getDay() + 6) % 7] || d.getTime() <= now.getTime()) continue;
            const day = add === 0 ? "today" : add === 1 ? "tomorrow" : Qt.locale("en_US").dayName(d.getDay(), Locale.ShortFormat);
            return day + " " + NotchDates.hhmm(s.minuteOfDay);
        }
        return "";
    }

    // ---- Daemon data: history and screen time ----
    property var history: []
    // Quarter-hour buckets {start (unix secs), apps {id: seconds}}, last 60 days.
    property var buckets: []
    property bool screenLoaded: false

    function requestHistory() {
        if (!sendCommand) return;
        const now = unixNow();
        sendCommand(JSON.stringify({ type: "focusHistory", from: now - 60 * 86400, to: now + 86400 }) + "\n");
    }

    function requestScreenTime() {
        if (!sendCommand) return;
        const now = unixNow();
        sendCommand(JSON.stringify({ type: "screenTimeGet", from: now - 60 * 86400, to: now + 3600 }) + "\n");
    }

    function requestRules() {
        if (sendCommand) sendCommand(JSON.stringify({ type: "wellbeingRulesGet" }) + "\n");
    }

    function onFocusHistory(reply) {
        history = reply.sessions || [];
    }

    function onFocusLogged(reply) {
        if (reply.ok) requestHistory();
    }

    function onScreenTime(reply) {
        buckets = reply.buckets || [];
        screenLoaded = true;
    }

    // ---- Derived numbers shared by the main page, the sub-views and the header ----
    property real nowSecs: Math.floor(Date.now() / 1000)
    Timer {
        interval: 30000
        running: wb.isOpen
        repeat: true
        onTriggered: {
            wb.nowSecs = Math.floor(Date.now() / 1000);
            wb.requestScreenTime();
        }
    }

    // The daemon socket may connect after startup: ask once more shortly after.
    Timer {
        interval: 2500
        running: true
        onTriggered: {
            wb.requestRules();
            wb.requestHistory();
            wb.requestScreenTime();
        }
    }
    onIsOpenChanged: if (isOpen) nowSecs = Math.floor(Date.now() / 1000)

    readonly property real today0: NotchWellbeing.dayStart(nowSecs, 0)
    readonly property real yesterday0: NotchWellbeing.dayStart(nowSecs, -1)
    readonly property int nowHour: new Date(nowSecs * 1000).getHours()
    readonly property var usageToday: NotchWellbeing.dayUsage(buckets, today0)
    readonly property var usageYesterday: NotchWellbeing.dayUsage(buckets, yesterday0)
    // Today so far against the same hours of yesterday (seconds).
    readonly property real deltaVsYesterday: NotchWellbeing.dayUsage(buckets, today0, nowHour).total - NotchWellbeing.dayUsage(buckets, yesterday0, nowHour).total
    readonly property var todaySessions: NotchWellbeing.between(history, today0, today0 + NotchWellbeing.day)
    readonly property real todayFocusSecs: NotchWellbeing.sumLength(todaySessions)

    onSendCommandChanged: {
        if (!sendCommand) return;
        requestRules();
        requestHistory();
        requestScreenTime();
    }

    Component.onCompleted: {
        if (sendCommand) requestRules();
        if (draftMinutes === 0) draftMinutes = rules.focusMinutes;
    }
}
