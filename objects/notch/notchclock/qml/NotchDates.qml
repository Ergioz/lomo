// Shared date and calendar helpers for the clock panel (and anything else
// that shows days). Days travel as `YYYY-MM-DD` keys, so they sort and compare
// as plain strings; months are zero-based like JavaScript `Date`.
//
// Wall clocks: a place's current wall time is a `Date` whose *UTC* fields hold
// the place's local time (`placeWall`); local-zone `Date`s are used only for
// events that arrive as UTC instants (`eventLocal`).
pragma Singleton
import QtQuick

QtObject {
    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]
    readonly property var monthShort: [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
    ]
    // Monday first, matching the month grid.
    readonly property var dayNames: ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    readonly property var dayShort: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    readonly property var dayLetters: ["M", "T", "W", "T", "F", "S", "S"]

    function pad(n) {
        return n < 10 ? "0" + n : String(n);
    }

    function key(y, m0, d) {
        return y + "-" + pad(m0 + 1) + "-" + pad(d);
    }

    // Key from the UTC fields of a wall-clock Date (see `placeWall`).
    function keyOfWall(date) {
        return key(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate());
    }

    // Key from the local-zone fields of a Date.
    function keyOfLocal(date) {
        return key(date.getFullYear(), date.getMonth(), date.getDate());
    }

    function parseKey(k) {
        return { y: parseInt(k.substr(0, 4)), m0: parseInt(k.substr(5, 2)) - 1, d: parseInt(k.substr(8, 2)) };
    }

    function utcMs(k) {
        const p = parseKey(k);
        return Date.UTC(p.y, p.m0, p.d);
    }

    function addDays(k, n) {
        const dt = new Date(utcMs(k) + n * 86400000);
        return key(dt.getUTCFullYear(), dt.getUTCMonth(), dt.getUTCDate());
    }

    function diffDays(a, b) {
        return Math.round((utcMs(a) - utcMs(b)) / 86400000);
    }

    // 0 = Monday … 6 = Sunday.
    function weekday(k) {
        return (new Date(utcMs(k)).getUTCDay() + 6) % 7;
    }

    function mondayOf(k) {
        return addDays(k, -weekday(k));
    }

    // Move a key by whole months, clamping the day (31 Jan + 1 month = 28 Feb).
    function addMonths(k, n) {
        const p = parseKey(k);
        const total = p.y * 12 + p.m0 + n;
        const y = Math.floor(total / 12);
        const m0 = total - y * 12;
        const last = new Date(Date.UTC(y, m0 + 1, 0)).getUTCDate();
        return key(y, m0, Math.min(p.d, last));
    }

    // ISO-8601 week number.
    function isoWeek(k) {
        const thursday = addDays(k, 3 - weekday(k));
        const p = parseKey(thursday);
        const jan1 = Date.UTC(p.y, 0, 1);
        return Math.floor((utcMs(thursday) - jan1) / 86400000 / 7) + 1;
    }

    // A month as a Monday-first grid of 35 or 42 cells.
    function monthCells(y, m0) {
        const first = key(y, m0, 1);
        const lead = weekday(first);
        const dim = new Date(Date.UTC(y, m0 + 1, 0)).getUTCDate();
        const total = lead + dim <= 35 ? 35 : 42;
        const start = addDays(first, -lead);
        const cells = [];
        for (let i = 0; i < total; i++) {
            const k = addDays(start, i);
            cells.push({ key: k, day: parseInt(k.substr(8, 2)), inMonth: parseKey(k).m0 === m0 });
        }
        return { cells: cells, rows: total / 7, first: cells[0].key, last: cells[total - 1].key };
    }

    // "Wed 16 Dec"
    function shortDate(k) {
        const p = parseKey(k);
        return dayShort[weekday(k)] + " " + p.d + " " + monthShort[p.m0];
    }

    // "Wednesday, December 16"
    function longDate(k) {
        const p = parseKey(k);
        return dayNames[weekday(k)] + ", " + monthNames[p.m0] + " " + p.d;
    }

    function hhmm(minutes) {
        const m = ((minutes % 1440) + 1440) % 1440;
        return pad(Math.floor(m / 60)) + ":" + pad(m % 60);
    }

    // "HH:MM" from the UTC fields of a wall-clock Date (see `placeWall`).
    function wallHhmm(date) {
        return pad(date.getUTCHours()) + ":" + pad(date.getUTCMinutes());
    }

    // Minutes since local midnight for an instant in the user's own zone.
    // Events carry local wall-clock times, so "now" on their axis is local.
    function localMinutes(ms) {
        const d = new Date(ms);
        return d.getHours() * 60 + d.getMinutes();
    }

    // --- Places and time zones ---

    // A Date whose UTC fields are the wall-clock time at `offsetSec` from UTC.
    function placeWall(nowMs, offsetSec) {
        return new Date(nowMs + offsetSec * 1000);
    }

    // "+8h", "-6h", "+5:30h", "same time".
    function offsetLabel(deltaSec) {
        if (deltaSec === 0) return "same time";
        const sign = deltaSec > 0 ? "+" : "-";
        const abs = Math.abs(deltaSec);
        const h = Math.floor(abs / 3600);
        const m = Math.round((abs % 3600) / 60);
        return sign + h + (m ? ":" + pad(m) : "") + "h";
    }

    // --- Holidays (Italy) ---

    // Easter Sunday of a year (Meeus/Jones/Butcher algorithm), as a key.
    function easter(y) {
        const a = y % 19;
        const b = Math.floor(y / 100);
        const c = y % 100;
        const d = Math.floor(b / 4);
        const e = b % 4;
        const f = Math.floor((b + 8) / 25);
        const g = Math.floor((b - f + 1) / 3);
        const h = (19 * a + b - d - g + 15) % 30;
        const i = Math.floor(c / 4);
        const k = c % 4;
        const l = (32 + 2 * e + 2 * i - h - k) % 7;
        const m = Math.floor((a + 11 * h + 22 * l) / 451);
        const month = Math.floor((h + l - 7 * m + 114) / 31);
        const day = ((h + l - 7 * m + 114) % 31) + 1;
        return key(y, month - 1, day);
    }

    // key -> name for a year's public holidays.
    function holidays(y) {
        const out = {};
        const fixed = [
            [0, 1, "New Year"], [0, 6, "Epiphany"], [3, 25, "Liberation Day"], [4, 1, "Labour Day"],
            [5, 2, "Republic Day"], [7, 15, "Assumption"], [10, 1, "All Saints"],
            [11, 8, "Immaculate Conception"], [11, 25, "Christmas"], [11, 26, "St. Stephen"]
        ];
        for (let i = 0; i < fixed.length; i++) out[key(y, fixed[i][0], fixed[i][1])] = fixed[i][2];
        const easterSunday = easter(y);
        out[easterSunday] = "Easter";
        out[addDays(easterSunday, 1)] = "Easter Monday";
        return out;
    }

    // --- Events ---

    // Normalize a daemon event into local keys and minutes. UTC instants are
    // converted with the local zone; everything else is already wall-clock.
    function eventLocal(e) {
        if (e.allDay) {
            return { allDay: true, startKey: e.start, endKey: e.end, startMin: 0, endMin: 1440 };
        }
        const parse = s => {
            const y = parseInt(s.substr(0, 4)), m = parseInt(s.substr(5, 2)) - 1, d = parseInt(s.substr(8, 2));
            const hh = parseInt(s.substr(11, 2)), mm = parseInt(s.substr(14, 2));
            if (e.utc) {
                const dt = new Date(Date.UTC(y, m, d, hh, mm));
                return { k: keyOfLocal(dt), min: dt.getHours() * 60 + dt.getMinutes() };
            }
            return { k: key(y, m, d), min: hh * 60 + mm };
        };
        const a = parse(e.start);
        const b = parse(e.end);
        return { allDay: false, startKey: a.k, endKey: b.k, startMin: a.min, endMin: b.min };
    }

    // Events touching `dayKey`, all-day first then by start time, with the
    // minutes clipped to that day.
    function eventsOn(events, dayKey) {
        const out = [];
        for (let i = 0; i < events.length; i++) {
            const e = events[i];
            const l = eventLocal(e);
            if (l.startKey > dayKey || l.endKey < dayKey) continue;
            // An event ending exactly at 00:00 belongs to the previous day only.
            if (!l.allDay && l.endKey === dayKey && l.endMin === 0 && l.startKey < dayKey) continue;
            out.push({
                event: e,
                allDay: l.allDay,
                startMin: l.startKey === dayKey ? l.startMin : 0,
                endMin: l.endKey === dayKey ? l.endMin : 1440
            });
        }
        out.sort((x, y) => (x.allDay !== y.allDay) ? (x.allDay ? -1 : 1) : x.startMin - y.startMin);
        return out;
    }

    // Per-day marker tones for the month grid: key -> array of 0/1 (calendar
    // index modulo 2), at most 3 each.
    function dayMarks(events, calendars) {
        const out = {};
        for (let i = 0; i < events.length; i++) {
            const e = events[i];
            const l = eventLocal(e);
            let tone = 0;
            for (let c = 0; c < calendars.length; c++) if (calendars[c].id === e.calendar) tone = c % 2;
            const last = l.endKey < addDays(l.startKey, 60) ? l.endKey : addDays(l.startKey, 60);
            for (let k = l.startKey; k <= last; k = addDays(k, 1)) {
                if (!out[k]) out[k] = [];
                if (out[k].length < 3) out[k].push(tone);
            }
        }
        return out;
    }

    // --- Quick add ---

    // Parse "dinner tomorrow 20:00-21:30", "gym mon 7pm", "Anna's birthday
    // 18/12". Returns null without a usable title.
    function parseQuickAdd(text, todayKey) {
        let rest = " " + text.trim() + " ";
        let date = todayKey;
        let start = "";
        let end = "";
        let m;

        const days = { mon: 0, tue: 1, wed: 2, thu: 3, fri: 4, sat: 5, sun: 6 };
        if ((m = rest.match(/\s(today)\s/i))) {
            rest = rest.replace(m[0], " ");
        } else if ((m = rest.match(/\s(tomorrow)\s/i))) {
            date = addDays(todayKey, 1);
            rest = rest.replace(m[0], " ");
        } else if ((m = rest.match(/\s(mon|tue|wed|thu|fri|sat|sun)[a-z]*\s/i))) {
            const target = days[m[1].toLowerCase()];
            let delta = (target - weekday(todayKey) + 7) % 7;
            if (delta === 0) delta = 7;
            date = addDays(todayKey, delta);
            rest = rest.replace(m[0], " ");
        } else if ((m = rest.match(/\s(\d{1,2})[\/.](\d{1,2})\s/))) {
            const dd = parseInt(m[1]), mo = parseInt(m[2]);
            if (dd >= 1 && dd <= 31 && mo >= 1 && mo <= 12) {
                const p = parseKey(todayKey);
                let cand = key(p.y, mo - 1, dd);
                if (cand < todayKey) cand = key(p.y + 1, mo - 1, dd);
                date = cand;
                rest = rest.replace(m[0], " ");
            }
        }

        const time = (h, min, ap) => {
            let hh = parseInt(h);
            const mm = min ? parseInt(min) : 0;
            if (ap) {
                const pm = ap.toLowerCase() === "pm";
                if (hh === 12) hh = pm ? 12 : 0;
                else if (pm) hh += 12;
            }
            if (hh > 23 || mm > 59) return "";
            return pad(hh) + ":" + pad(mm);
        };
        const range = rest.match(/\s(\d{1,2})(?::(\d{2}))?\s*(am|pm)?\s*[-–]\s*(\d{1,2})(?::(\d{2}))?\s*(am|pm)?\s/i);
        const single = rest.match(/\s(?:at\s+)?(\d{1,2}):(\d{2})\s*(am|pm)?\s/i)
            || rest.match(/\s(?:at\s+)?(\d{1,2})()\s*(am|pm)\s/i);
        if (range) {
            start = time(range[1], range[2], range[3] || range[6]);
            end = time(range[4], range[5], range[6]);
            rest = rest.replace(range[0], " ");
        } else if (single) {
            start = time(single[1], single[2], single[3]);
            rest = rest.replace(single[0], " ");
        }

        const title = rest.replace(/\s+/g, " ").replace(/\s(at|on|from)\s*$/i, "").trim();
        if (!title) return null;
        return { title: title, date: date, start: start, end: end, allDay: start === "" };
    }
}
