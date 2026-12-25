// Shared value formatters for notch panels (durations and clock-style times).
pragma Singleton
import QtQuick

QtObject {
    // "0:00" / "1:02:15" style media position; invalid or negative input yields "0:00".
    function mediaTime(sec) {
        if (!sec || sec < 0 || !isFinite(sec)) return "0:00";
        const s = Math.floor(sec);
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        const r = s % 60;
        const rs = r < 10 ? "0" + r : String(r);
        if (h > 0) return h + ":" + (m < 10 ? "0" + m : m) + ":" + rs;
        return m + ":" + rs;
    }

    // Height of a NotchHintFooter with `rows` shortcut rows: 0 without rows,
    // 22 collapsed, 22 + 5 + 16 per row + 5 between rows expanded. The footer
    // and every panel that sizes the notch around it use this one formula.
    function hintFooterHeight(rows, expanded) {
        if (rows <= 0) return 0;
        return expanded ? 22 + 5 + rows * 16 + (rows - 1) * 5 : 22;
    }

    // Footer row shared by the three Battery tab roots.
    readonly property var tabsHintRow: [
        { key: "⇥", label: "Next Tab" },
        { key: "1-3", label: "Tabs" },
        { key: "⇧+⇥", label: "Widget" },
        { key: "Esc", label: "Close" }
    ]

    // Footer rows while a search field has focus: it accepts only ↓/↵ and Esc.
    function searchHintRows(escLabel) {
        return [[{ key: "↓/↵", label: "To list" }, { key: "Esc", label: escLabel || "Back" }]];
    }

    // Index of the first item of `list` whose `prop` equals `value`, -1 if none.
    // Lists that re-sort on every poll restore the focus through this.
    function indexByKey(list, prop, value) {
        for (let i = 0; i < list.length; i++) {
            if (list[i][prop] === value) return i;
        }
        return -1;
    }

    // Keys that may auto-repeat while held (focus movement and slider steps).
    // Every other key acts once: a held K must not arm and then confirm a kill.
    function isNavKey(key) {
        return key === Qt.Key_Up || key === Qt.Key_Down
            || key === Qt.Key_Left || key === Qt.Key_Right;
    }

    // "MM:SS" zero-padded countdown.
    function timer(sec) {
        const m = Math.floor(sec / 60);
        const s = sec % 60;
        return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s);
    }

    // "1h 05m" / "42m" battery durations; empty for non-positive input.
    function duration(secs) {
        if (!secs || secs <= 0) return "";
        const totalMin = Math.round(secs / 60);
        const h = Math.floor(totalMin / 60);
        const m = totalMin % 60;
        if (h > 0) return h + "h " + (m < 10 ? "0" : "") + m + "m";
        return m + "m";
    }
}
