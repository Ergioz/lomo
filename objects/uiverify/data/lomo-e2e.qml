// Harness for `lomo-e2e`: the real clock panel in a floating window, talking
// to a real, isolated `lomo-ctl daemon`. Env: E2E_SOCK (daemon socket),
// E2E_MODE (dark|light), E2E_SEED (1 = add sample places, events and a task).
import Quickshell
import Quickshell.Io
import QtQuick
import "../../uikit/qml"
import "../../notch/qml"
import "../../notch/notchclock/qml"

ShellRoot {
    id: root
    function withAlpha(hex, alpha) { const c = Qt.color(hex); return Qt.rgba(c.r, c.g, c.b, alpha); }

    FileView {
        id: paletteFile
        path: Quickshell.env("HOME") + "/.config/lomo/palettes/scuro-1.json"
        adapter: JsonAdapter { id: pal; property string name: ""; property var dark: ({}); property var light: ({}) }
    }
    readonly property string mode: Quickshell.env("E2E_MODE") || "dark"
    readonly property var src: Object.assign({ name: pal.name, mode: mode }, mode === "light" ? pal.light : pal.dark)
    Connections { target: Quickshell; function onReloadCompleted() { Quickshell.inhibitReloadPopup(); } }
    NotchTheme { id: nt; sourceTheme: root.src; withAlpha: root.withAlpha }

    Socket {
        id: daemon
        path: Quickshell.env("E2E_SOCK")
        parser: SplitParser { onRead: data => root.onLine(data) }
        Component.onCompleted: connected = true
    }
    function send(obj) { daemon.write(JSON.stringify(obj) + "\n"); daemon.flush(); }
    function onLine(line) {
        let r;
        try { r = JSON.parse(line); } catch (e) { return; }
        if (!DaemonRoutes.routeClock(r, panel)) return;
        console.log("E2E", r.type, r.error || "");
    }

    FloatingWindow {
        visible: true
        title: "lomo e2e"
        implicitWidth: 460
        implicitHeight: 640
        color: root.mode === "light" ? "#d8d8d8" : "#101010"
        FocusScope {
            id: scope
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) { panel.handleEscape(); event.accepted = true; return; }
                if (panel.handleKeyPressed(event)) event.accepted = true;
            }
        }
        Rectangle {
            x: 14; y: 14
            width: panel.preferredWidth; height: panel.preferredHeight
            color: nt.bg; radius: 22
            Item {
                x: 22; y: 44; width: parent.width - 44; height: parent.height - 66
                IslandClockPanel {
                    id: panel
                    anchors.fill: parent
                    theme: nt
                    isOpen: true
                    sendCommand: line => { daemon.write(line); daemon.flush(); }
                    onFocusRestoreRequested: scope.forceActiveFocus()
                    Component.onCompleted: { if (Quickshell.env("E2E_TAB")) selectTab(parseInt(Quickshell.env("E2E_TAB"))); }
                }
            }
        }
    }

    Timer {
        interval: 800; running: Quickshell.env("E2E_SEED") === "1"; repeat: false
        onTriggered: {
            const today = NotchDates.keyOfLocal(new Date());
            root.send({ type: "placesAdd", name: "Rome", country: "Italy", region: "Lazio", lat: 41.89, lon: 12.51, timezone: "Europe/Rome" });
            root.send({ type: "placesAdd", name: "Tokyo", country: "Japan", region: "Tokyo", lat: 35.68, lon: 139.69, timezone: "Asia/Tokyo" });
            root.send({ type: "calendarAdd", calendar: "work", title: "Team sync", date: today, start: "15:00", end: "16:00", allDay: false });
            root.send({ type: "calendarAdd", calendar: "personal", title: "Birthday", date: NotchDates.addDays(today, 2), allDay: true });
            root.send({ type: "taskAdd", title: "Renew train card", due: NotchDates.addDays(today, 3) });
        }
    }
}
