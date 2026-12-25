// Pure helpers for the Wellbeing views: group the daemon's hour buckets into
// local days and weeks, and summarise the focus history. Times are Unix
// seconds; every day boundary is local midnight (Qt knows the local zone).
pragma Singleton
import QtQuick

QtObject {
    readonly property int hour: 3600
    readonly property int day: 86400

    // Local midnight (Unix secs) of the day `shift` days from the day of `secs`.
    function dayStart(secs, shift) {
        const d = new Date(secs * 1000);
        return Math.floor(new Date(d.getFullYear(), d.getMonth(), d.getDate() + (shift || 0)).getTime() / 1000);
    }

    // Local Monday (Unix secs) of the week `shift` weeks from the week of `secs`.
    function weekStart(secs, shift) {
        const d = new Date(secs * 1000);
        const back = (d.getDay() + 6) % 7;
        return Math.floor(new Date(d.getFullYear(), d.getMonth(), d.getDate() - back + 7 * (shift || 0)).getTime() / 1000);
    }

    // One local day: 24 hourly totals, per-app totals and the day total.
    // `upTo` (optional) only counts hours before that hour of the day.
    function dayUsage(buckets, startSecs, upTo) {
        const limit = upTo === undefined ? 24 : upTo;
        const hours = [];
        for (let i = 0; i < 24; i++) hours.push(0);
        const apps = {};
        let total = 0;
        const end = dayStart(startSecs, 1);
        for (let i = 0; i < buckets.length; i++) {
            const b = buckets[i];
            if (b.start < startSecs || b.start >= end) continue;
            const idx = Math.min(23, Math.floor((b.start - startSecs) / hour));
            if (idx >= limit) continue;
            for (const app in b.apps) {
                hours[idx] += b.apps[app];
                apps[app] = (apps[app] || 0) + b.apps[app];
                total += b.apps[app];
            }
        }
        return { hours: hours, apps: apps, total: total };
    }

    // One local week from Monday: 7 daily totals, per-app totals, the total.
    function weekUsage(buckets, mondaySecs) {
        const days = [];
        const apps = {};
        let total = 0;
        for (let i = 0; i < 7; i++) {
            const u = dayUsage(buckets, dayStart(mondaySecs, i));
            days.push(u.total);
            total += u.total;
            for (const app in u.apps) apps[app] = (apps[app] || 0) + u.apps[app];
        }
        return { days: days, apps: apps, total: total };
    }

    // [{ id, secs }] sorted by time, biggest first; the tail beyond `max` is
    // folded into one "other" row.
    function topApps(apps, max) {
        const rows = [];
        for (const id in apps) if (apps[id] > 0) rows.push({ id: id, secs: apps[id] });
        rows.sort((a, b) => b.secs - a.secs);
        if (rows.length <= max) return rows;
        const head = rows.slice(0, max - 1);
        let rest = 0;
        for (let i = max - 1; i < rows.length; i++) rest += rows[i].secs;
        head.push({ id: "", secs: rest });
        return head;
    }

    // Apps of one hour of the day: { id: secs }.
    function hourApps(buckets, startSecs, idx) {
        const out = {};
        for (let i = 0; i < buckets.length; i++) {
            const b = buckets[i];
            if (Math.min(23, Math.floor((b.start - startSecs) / hour)) !== idx || b.start < startSecs || b.start >= dayStart(startSecs, 1)) continue;
            for (const app in b.apps) out[app] = (out[app] || 0) + b.apps[app];
        }
        return out;
    }

    // A NotchGlyph name for an app id.
    function appGlyph(id) {
        const k = (id || "").toLowerCase();
        if (/(ghostty|kitty|alacritty|foot|wezterm|konsole|term)/.test(k)) return "terminal";
        if (/(librewolf|firefox|chrom|brave|zen|vivaldi|browser)/.test(k)) return "globe";
        if (/(zed|code|vim|cursor|jetbrains|idea|sublime|emacs|obsidian)/.test(k)) return "edit";
        if (/(spotify|mpv|vlc|music)/.test(k)) return "music_note";
        if (/(nautilus|dolphin|thunar|yazi|files)/.test(k)) return "folder";
        return "menu";
    }

    // Friendly name of an app id ("com.mitchellh.ghostty" -> "Ghostty").
    function appName(id) {
        if (!id) return "Other";
        const last = id.split(".").pop();
        const clean = last.replace(/[-_]/g, " ");
        return clean.charAt(0).toUpperCase() + clean.slice(1);
    }

    // "4h 12m" / "42m" / "0m".
    function span(secs) {
        if (secs > 0 && secs < 30) return "<1m";
        const m = Math.round(secs / 60);
        const h = Math.floor(m / 60);
        return h > 0 ? h + "h " + (m % 60 < 10 ? "0" : "") + (m % 60) + "m" : m + "m";
    }

    // "+55m" style difference.
    function diff(secs) {
        return (secs >= 0 ? "" : "-") + span(Math.abs(secs));
    }

    // ---- Focus history ----

    // Seconds actually focused in a session: the time the timer ran, i.e. the
    // span minus idle pauses (older entries have no `active`, the span counts).
    function lengthOf(s) {
        if (s.active !== undefined && s.active !== null) return Math.max(0, s.active);
        return Math.max(0, s.end - s.start);
    }

    // "10:00 - 10:25" with " · stopped early" for a session that was stopped.
    function sessionRange(s) {
        return clock(s.start) + " - " + clock(s.end) + (s.completed ? "" : " · stopped early");
    }

    // Sessions that started in [from, to).
    function between(history, from, to) {
        return history.filter(s => s.start >= from && s.start < to);
    }

    function sumLength(list) {
        let t = 0;
        for (let i = 0; i < list.length; i++) t += lengthOf(list[i]);
        return t;
    }

    // Per-day focused seconds for the week starting at `mondaySecs`.
    function weekFocus(history, mondaySecs) {
        const out = [];
        for (let i = 0; i < 7; i++) out.push(sumLength(between(history, dayStart(mondaySecs, i), dayStart(mondaySecs, i + 1))));
        return out;
    }

    // Day headings, newest first: [{ label, sessions }].
    function groupByDay(history, nowSecs, maxDays) {
        const today = dayStart(nowSecs, 0);
        const groups = [];
        for (let i = 0; i < history.length; i++) {
            const s = history[i];
            const start = dayStart(s.start, 0);
            let g = groups.length > 0 ? groups[groups.length - 1] : null;
            if (!g || g.start !== start) {
                if (groups.length >= maxDays) break;
                const shift = Math.round((today - start) / day);
                const label = shift === 0 ? "TODAY" : shift === 1 ? "YESTERDAY"
                    : Qt.locale("en_US").dayName(new Date(start * 1000).getDay(), Locale.ShortFormat).toUpperCase() + " " + new Date(start * 1000).getDate();
                g = { start: start, label: label, sessions: [] };
                groups.push(g);
            }
            g.sessions.push(s);
        }
        return groups;
    }

    function clock(secs) {
        const d = new Date(secs * 1000);
        return (d.getHours() < 10 ? "0" : "") + d.getHours() + ":" + (d.getMinutes() < 10 ? "0" : "") + d.getMinutes();
    }
}
