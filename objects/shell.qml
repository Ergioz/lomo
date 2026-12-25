//@ pragma UseQApplication
// lomo-shell: crossfading wallpaper on the compositor background layer plus
// the Single Dynamic Island (idle notch, per-widget panels, transient
// takeovers); the launcher is the clock panel's Launcher tab, opened by a
// compositor key through a runtime trigger file. Compositor state arrives as
// NDJSON snapshots from `lomo-ctl daemon`; the Active Theme is live-watched
// from `~/.cache/theme/current.json`.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.SystemTray
import "lockscreen/qml"
import "notch/qml"
import "windowbox/qml"

ShellRoot {
    id: root

    // --- Compositor state, streamed by `lomo-ctl daemon` ---
    property var workspaces: []
    property var windows: []
    property var focusedWindow: null
    property bool overviewOpen: false
    // Held Super / Shift / mouse buttons ({"super", "shift", "mouseLeft", "mouseRight"}),
    // pushed by the daemon the moment they change (the window box hides on Super+Shift).
    property var modifiers: ({})

    // --- Tray menu state ---
    property var trayItem: null
    property Item trayIconItem: null

    property string clockText: Qt.formatDateTime(new Date(), "HH:mm")
    property string clockSecondsText: Qt.formatDateTime(new Date(), "HH:mm:ss")
    property string dateText: Qt.formatDateTime(new Date(), "ddd dd MMM").toUpperCase()

    readonly property string cacheHome: Quickshell.env("XDG_CACHE_HOME")
        || (Quickshell.env("HOME") + "/.cache")
    readonly property string themePath: Quickshell.env("LOMO_THEME_FILE")
        || (cacheHome + "/theme/current.json")
    readonly property string daemonPath: Quickshell.env("LOMO_DAEMON_SOCKET")
        || ((Quickshell.env("XDG_RUNTIME_DIR") || "") + "/lomo/daemon.sock")
    readonly property string launcherTriggerPath: Quickshell.env("LOMO_LAUNCHER_FILE")
        || ((Quickshell.env("XDG_RUNTIME_DIR") || "") + "/lomo/launcher.json")
    readonly property string lockTriggerPath: Quickshell.env("LOMO_LOCK_FILE")
        || ((Quickshell.env("XDG_RUNTIME_DIR") || "") + "/lomo/lock.json")
    readonly property string notchDebugTriggerPath: Quickshell.env("LOMO_NOTCH_DEBUG_FILE")
        || ((Quickshell.env("XDG_RUNTIME_DIR") || "") + "/lomo/notch-debug.json")

    function withAlpha(hex, alpha) {
        let c = Qt.color(hex);
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }

    function applySnapshot(line) {
        let snap;
        try {
            snap = JSON.parse(line);
        } catch (e) {
            console.warn("lomo-shell: ignoring bad daemon line:", e);
            return;
        }
        // Broadcast to every client, not a reply to a request: not for any panel.
        if (snap.type === "modifiers") {
            modifiers = snap;
            return;
        }
        // Per-request replies (launcher searches, theme palette lists, VPN
        // status, brightness) go to the island panel that asked; snapshot
        // lines have no `type` tag.
        if (DaemonRoutes.routeIsland(snap, island)) return;
        // Any other tagged reply (e.g. killProcessResult) is not a snapshot;
        // falling through would wipe workspaces and windows.
        if (snap.type) return;
        workspaces = snap.workspaces || [];
        windows = snap.windows || [];
        focusedWindow = snap.focusedWindow || null;
        overviewOpen = !!snap.overviewOpen;
    }

    function focusWorkspace(id) {
        sendDaemonCommand(JSON.stringify({ type: "focusWorkspace", id: id }) + "\n");
    }

    // The link is a fresh `Socket` per attempt (see the Loader below): none while it is down.
    function sendDaemonCommand(line) {
        if (!link.item || !link.item.connected) return;
        link.item.write(line);
        link.item.flush();
    }

    // The launcher is the clock panel's Launcher tab: the compositor key
    // opens it, and pressing it again closes it.
    function toggleLauncher() {
        const clock = island.clockPanel;
        if (island.panelOwner === island.panels.clock && clock.tabIndex === clock.tabLauncher) {
            island.closePanel();
            return;
        }
        island.openPanel(island.panels.clock, clock.tabLauncher);
        island.forceActiveFocus();
    }

    function lockSession() {
        if (lockscreen.active) return;
        island.closePanel();
        lockscreen.active = true;
    }

    function openTrayMenu(item, iconItem) {
        trayItem = item;
        trayIconItem = iconItem;
        if (item.hasMenu) {
            trayMenu.anchor.item = iconItem;
            trayMenu.open();
        } else {
            item.activate();
        }
    }

    // --- Active Theme, live-watched (FileView + JsonAdapter) ---
    FileView {
        id: themeFile
        path: root.themePath
        watchChanges: true
        onFileChanged: reload()
        adapter: JsonAdapter {
            id: theme
            property string name: ""
            property string paletteId: ""
            property string scheme: ""
            property string mode: "dark"
            property string wallpaper: ""
            property string wallpaperPath: ""
            property string bg: "#0f1115"
            property string surface: "#161920"
            property string surfaceHigh: "#1e232d"
            property string fg: "#e6edf3"
            property string fgMuted: "#9aa4b2"
            property string accent: "#7aa2f7"
            property string accentFg: "#0f1115"
            property string secondary: "#bb9af7"
            property string secondaryFg: "#0f1115"
            property string border: "#2d3545"
            property string borderMuted: "#1f2532"
            property string error: "#f7768e"
            property string errorFg: "#0f1115"
            property var ansi: []
            // One line per live repaint: the evidence the Active Theme file
            // watcher fired, visible in `journalctl --user -u lomo-shell`.
            // (Fired in schema order: `mode` lands after `name`.)
            onNameChanged: console.log("lomo-shell: active theme:", name)
            onModeChanged: console.log("lomo-shell: active polarity:", mode)
        }
    }

    // --- Daemon connection with reconnection loop ---
    // A restart of the daemon (every `switch`) closes the socket. A `Socket` that has failed
    // once does not reliably connect again when `connected` is set back to true (seen after a
    // `switch`: one refused attempt, then silence, and every window band froze), so each
    // attempt is a new `Socket` made by the `Loader`: nothing is left over from the last one.
    // A watchdog also treats a silent link as dead: 6s with nothing after a connect, 2 minutes
    // of silence on a link that has talked (a snapshot arrives on every compositor event, but
    // an idle desktop sends none; the reconnect costs one snapshot).
    property real connectAttemptMs: 0
    property real lastDataMs: 0
    function reconnect() {
        link.active = false;
        retry.restart();
    }

    Loader {
        id: link
        active: true
        sourceComponent: Socket {
            id: daemon
            path: root.daemonPath
            parser: SplitParser {
                onRead: data => {
                    root.lastDataMs = Date.now();
                    root.applySnapshot(data);
                }
            }
            Component.onCompleted: if (path) {
                root.connectAttemptMs = Date.now();
                connected = true;
            }
            onConnectedChanged: if (connected) {
                root.sendDaemonCommand(JSON.stringify({ type: "themeList" }) + "\n");
                root.sendDaemonCommand(JSON.stringify({ type: "displayStateGet" }) + "\n");
                root.sendDaemonCommand(JSON.stringify({ type: "brightnessGet" }) + "\n");
            }
            onError: err => {
                console.warn("lomo-shell: daemon socket error (" + err + "); retrying in 2s");
                root.reconnect();
            }
        }
    }

    Timer {
        id: retry
        interval: 2000
        onTriggered: link.active = true
    }

    Timer {
        interval: 3000
        running: link.active
        repeat: true
        onTriggered: {
            const now = Date.now();
            const talked = root.lastDataMs >= root.connectAttemptMs;
            const silent = now - (talked ? root.lastDataMs : root.connectAttemptMs);
            if (silent > (talked ? 120000 : 6000)) {
                console.warn("lomo-shell: daemon link silent for " + Math.round(silent / 1000) + "s; reconnecting");
                root.reconnect();
            }
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            const now = new Date();
            clockText = Qt.formatDateTime(now, "HH:mm");
            clockSecondsText = Qt.formatDateTime(now, "HH:mm:ss");
            dateText = Qt.formatDateTime(now, "ddd dd MMM").toUpperCase();
        }
    }

    // Player pinned from the media panel's Players list; null = automatic.
    // A pin that no longer exists in `Mpris.players` is ignored.
    property var pinnedPlayer: null

    // Preferred media player: the pinned one, else a playing one over a paused one.
    readonly property var mediaPlayer: {
        const players = Mpris.players.values;
        if (pinnedPlayer && players.indexOf(pinnedPlayer) >= 0) return pinnedPlayer;
        let chosen = null;
        for (let i = 0; i < players.length; i++) {
            const p = players[i];
            if (p.playbackState === MprisPlaybackState.Playing) {
                chosen = p;
                break;
            }
            if (!chosen && p.playbackState === MprisPlaybackState.Paused) chosen = p;
        }
        return chosen;
    }
    readonly property string mediaText: {
        const p = mediaPlayer;
        if (!p) return "";
        const artist = p.trackArtist || "";
        const title = p.trackTitle || "";
        if (title && artist) return artist + " — " + title;
        return title || artist || p.identity || "";
    }

    // --- Wallpaper: WlrLayer.Background with crossfade on theme change ---
    PanelWindow {
        id: wallpaperWindow
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusiveZone: -1
        color: theme.bg
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "lomo-shell-wallpaper"

        property string currentWallpaper: theme.wallpaperPath
        property var front: null
        property var incoming: null
        readonly property int decodeEdge: Math.max(
            1,
            Math.ceil(Math.max(width, height) * Math.max(1, Screen.devicePixelRatio || 1))
        )

        function setWallpaper() {
            if (!currentWallpaper) return;
            if (front && front.source === currentWallpaper) return;
            incoming = front === wpA ? wpB : wpA;
            incoming.source = currentWallpaper;
        }

        // Fade the newly loaded image in over the previous one.
        function imageReady(img) {
            if (img !== incoming) return;
            img.opacity = 1;
            if (front) front.opacity = 0;
            front = img;
            incoming = null;
        }

        onCurrentWallpaperChanged: setWallpaper()
        Component.onCompleted: setWallpaper()

        Image {
            id: wpA
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(wallpaperWindow.decodeEdge, wallpaperWindow.decodeEdge)
            asynchronous: true
            cache: false
            opacity: 0
            Behavior on opacity {
                NumberAnimation { duration: 400; easing.type: Easing.InOutQuad }
            }
            onOpacityChanged: {
                if (opacity === 0 && wallpaperWindow.front !== wpA && wallpaperWindow.incoming !== wpA) {
                    source = "";
                }
            }
            onStatusChanged: {
                if (status === Image.Ready) wallpaperWindow.imageReady(wpA);
                else if (status === Image.Error) {
                    console.warn("lomo-shell: failed to load wallpaper " + source);
                    wallpaperWindow.incoming = null;
                }
            }
        }

        Image {
            id: wpB
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(wallpaperWindow.decodeEdge, wallpaperWindow.decodeEdge)
            asynchronous: true
            cache: false
            opacity: 0
            Behavior on opacity {
                NumberAnimation { duration: 400; easing.type: Easing.InOutQuad }
            }
            onOpacityChanged: {
                if (opacity === 0 && wallpaperWindow.front !== wpB && wallpaperWindow.incoming !== wpB) {
                    source = "";
                }
            }
            onStatusChanged: {
                if (status === Image.Ready) wallpaperWindow.imageReady(wpB);
                else if (status === Image.Error) {
                    console.warn("lomo-shell: failed to load wallpaper " + source);
                    wallpaperWindow.incoming = null;
                }
            }
        }
    }

    readonly property real screenFrameThickness: 4
    // The strip Niri keeps free at the top of every output (the notch bar's exclusive zone).
    // It must leave a window tile a whole number of logical pixels: a client's size is a
    // whole number, so a fractional tile (864 - 42 - 32 = 790.4 at scale 1.25) leaves a
    // half-physical-pixel dark line between the window and its ring. At scale 1.25 that
    // means a multiple of 4.
    // The notch bar is 38 high; `barClearance` is the air between it and the windows (their
    // band sits in the gap below the zone, so without it band and notch read as one block).
    readonly property real barClearance: 10
    readonly property real notchBarHeight: 38
    readonly property real barZone: notchBarHeight + screenFrameThickness + barClearance

    // --- Perimeter Screen Frame (pure black in dark mode, pure white in light mode) ---
    ScreenFrame {
        id: screenFrame
        thickness: root.screenFrameThickness
        frameColor: island.notchTheme.bg
        overviewOpen: root.overviewOpen
    }

    // --- Window boxes: the band above every floating window (the ring is Niri's own) ---
    WindowBoxes {
        theme: island.notchTheme
        windows: root.windows
        workspaces: root.workspaces
        focusedId: root.focusedWindow ? root.focusedWindow.id : -1
        overviewOpen: root.overviewOpen
        modifiers: root.modifiers
        workTop: root.barZone
        notchScreen: barWindow.screen
        notchWidth: island.width
        notchBottom: root.screenFrameThickness + island.height
        onCommand: line => root.sendDaemonCommand(line)
    }

    // --- Fullscreen: Niri draws a fullscreen window over the Top layer, where the notch and
    // the bands live. FullscreenNotch tucks the notch away (and back) and puts a pill on the
    // Overlay layer for exit / close / the real notch. ---
    FullscreenNotch {
        id: fullscreenNotch
        theme: island.notchTheme
        windows: root.windows
        workspaces: root.workspaces
        notchScreen: barWindow.screen
        notchHeight: island.height
        panelOpen: island.panelOpen
        notchHovered: islandHover.hovered
        frameThickness: root.screenFrameThickness
        onCommand: line => root.sendDaemonCommand(line)
    }

    // --- Click-outside backdrop for open notch panels ---
    // Declared before barWindow on WlrLayer.Overlay (the notch's layer, see barWindow) and kept mapped so Wayland
    // layer-surface stacking never flips it above the notch. When a panel is
    // open, its input mask catches clicks outside the notch to close it;
    // hovering outside does nothing.
    PanelWindow {
        id: notchBackdrop
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusiveZone: -1
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "lomo-shell-notch-backdrop"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        color: "transparent"
        mask: Region {
            item: island.panelOpen ? backdropMouse : null
        }

        MouseArea {
            id: backdropMouse
            anchors.fill: parent
            hoverEnabled: false
            acceptedButtons: Qt.AllButtons
            onPressed: island.closePanel()
        }
    }

    // --- Apple-style AMOLED Notch ---
    PanelWindow {
        id: barWindow
        anchors {
            top: true
        }
        // Centered surface sized to the max expanded notch (392 + 2*16 ears +
        // spring overshoot) and tall enough for every tab/sub-view (including
        // Launcher with window strip + expanded hints) so Wayland never
        // reallocates the layer-shell buffer mid-animation and idle ticks only
        // composite a compact region instead of a full-screen-width texture.
        implicitWidth: 460
        implicitHeight: Math.max(640, Math.ceil(island.targetHeight) + 12) + root.screenFrameThickness
        exclusiveZone: root.barZone
        mask: Region {
            item: island
        }
        WlrLayershell.namespace: "lomo-shell-bar"
        // Overlay always: Niri hides the Top layer under a fullscreen window the instant it
        // goes fullscreen, so the notch tucks itself away (and comes back) with its own
        // slide (`FullscreenNotch.islandInset`) instead of vanishing.
        WlrLayershell.layer: WlrLayer.Overlay
        // Exclusive focus while a notch panel is open so global keybinds
        // (Mod+Comma / Mod+M / Mod+X) deliver arrows, Enter, L/S/E/R/P, and
        // Escape straight to the panel without needing an extra mouse click.
        WlrLayershell.keyboardFocus: island.panelOpen
            ? WlrKeyboardFocus.Exclusive
            : WlrKeyboardFocus.None
        color: "transparent"

        Island {
            id: island
            onPanelOpenChanged: {
                if (panelOpen) Qt.callLater(() => island.forceActiveFocus());
            }
            // Anchored from inside Island.qml: flush to the top screen frame, centered.
            // The screen frame is hidden under a fullscreen window: no gap to the top edge then.
            frameThickness: fullscreenNotch.islandInset
            theme: theme
            withAlpha: root.withAlpha
            workspaces: root.workspaces
            windows: root.windows
            focusedWindow: root.focusedWindow
            clockText: root.clockText
            clockSecondsText: root.clockSecondsText
            dateText: root.dateText
            mediaText: root.mediaText
            mediaPlayer: root.mediaPlayer
            pinnedPlayer: root.pinnedPlayer
            overviewOpen: root.overviewOpen
            focusWorkspace: root.focusWorkspace
            openTrayMenu: root.openTrayMenu
            sendCommand: root.sendDaemonCommand
            onLockRequested: root.lockSession()
            HoverHandler { id: islandHover }
        }
    }

    // Platform menu for tray items, anchored under the clicked icon.
    QsMenuAnchor {
        id: trayMenu
        menu: root.trayItem && root.trayItem.hasMenu ? root.trayItem.menu : null
        anchor.item: root.trayIconItem
        anchor.gravity: Edges.Bottom | Edges.Left
    }

    // --- Launcher trigger: `lomo-ctl launcher toggle` (bound to a compositor
    // key) writes the runtime trigger file, which opens the clock panel's
    // Launcher tab.
    // Armed only after the first successful load: a trigger file that
    // predates this shell session must not open the Launcher on startup.
    property bool launcherArmed: false

    FileView {
        id: launcherTrigger
        path: root.launcherTriggerPath
        watchChanges: true
        onFileChanged: reload()
        onLoadedChanged: if (loaded) root.launcherArmed = true
        adapter: JsonAdapter {
            id: launcherEvent
            property string action: ""
            // Every toggle rewrites the file with a new seq, so firing on
            // `seq` alone guarantees exactly one trigger per file write.
            property real seq: 0
            onSeqChanged: root.onLauncherTrigger()
        }
    }

    // Trigger files outlive reloads and restarts, and the adapter can replay the
    // stored event while a reload loads it. Only act on events written just now
    // (`seqPerMs`: `seqMillis` for unix millis, `seqNanos` for unix nanos).
    readonly property real seqMillis: 1
    readonly property real seqNanos: 1e6
    function isFreshTrigger(seq, seqPerMs) {
        return Math.abs(Date.now() - seq / seqPerMs) < 5000;
    }

    function onLauncherTrigger() {
        if (launcherArmed && isFreshTrigger(launcherEvent.seq, seqMillis) && launcherEvent.action === "toggle") {
            toggleLauncher();
        }
    }

    // --- Lockscreen: lazy-loaded WlSessionLock + PAM, triggered via
    // `lomo-ctl lock` or the notch Power panel. Same Loader +
    // armed-trigger pattern as Launcher.
    Loader {
        id: lockscreen
        active: false
        onActiveChanged: if (active) {
            setSource("lockscreen/qml/Lockscreen.qml", {
                theme: theme
            });
        }
        onLoaded: item.unlocked.connect(() => lockscreen.active = false)
    }

    property bool lockArmed: false

    FileView {
        id: lockTrigger
        path: root.lockTriggerPath
        watchChanges: true
        onFileChanged: reload()
        onLoadedChanged: if (loaded) root.lockArmed = true
        onLoadFailed: root.lockArmed = true
        adapter: JsonAdapter {
            id: lockEvent
            property string action: ""
            property real seq: 0
            onSeqChanged: root.onLockTrigger()
        }
    }

    function onLockTrigger() {
        if (lockArmed && isFreshTrigger(lockEvent.seq, seqMillis) && lockEvent.action === "lock") {
            lockSession();
        }
    }

    // --- Notch debug trigger: lets `lomo-snap panel <owner>` open/close a
    // specific notch panel programmatically for visual verification. ---
    property bool notchDebugArmed: false
    property real lastNotchDebugSeq: 0

    FileView {
        id: notchDebugTrigger
        path: root.notchDebugTriggerPath
        watchChanges: true
        onFileChanged: reload()
        onLoadedChanged: if (loaded) {
            root.lastNotchDebugSeq = notchDebugEvent.seq;
            root.notchDebugArmed = true;
        }
        onLoadFailed: root.notchDebugArmed = true
        adapter: JsonAdapter {
            id: notchDebugEvent
            property string panel: ""
            property int tab: -1
            property string sub: ""
            property bool toggle: false
            property real seq: 0
            // `seq` is written last in schema order and is unique per trigger;
            // firing on panel/tab as well would toggle twice on a single press.
            onSeqChanged: root.onNotchDebugTrigger()
        }
    }

    // Route the media panel's player pin straight to the player selection.
    Connections {
        target: island.mediaPanel
        function onPlayerPicked(player) {
            root.pinnedPlayer = player;
        }
    }

    function onNotchDebugTrigger() {
        if (!notchDebugArmed) return;
        if (!isFreshTrigger(notchDebugEvent.seq, seqNanos)) return;
        if (notchDebugEvent.seq === lastNotchDebugSeq) return;
        lastNotchDebugSeq = notchDebugEvent.seq;
        const p = notchDebugEvent.panel;
        const t = notchDebugEvent.tab;
        if (!p || p === "none") {
            island.closePanel();
            return;
        }
        if (notchDebugEvent.toggle && island.panelOwner === p) {
            if (p !== island.panels.battery || t < 0 || island.batteryPanel.tabIndex === t) {
                island.closePanel();
                return;
            }
        }
        island.openPanel(p, t);
        if (p === island.panels.battery && notchDebugEvent.sub !== "") {
            if (t === 1) island.batteryPanel.openMonitorSubView(notchDebugEvent.sub);
            else island.batteryPanel.openSubView(notchDebugEvent.sub);
        }
        island.forceActiveFocus();
    }

    // --- Intercept Quickshell reload popup and surface it in the notch ---
    Connections {
        target: Quickshell
        function onReloadCompleted() {
            Quickshell.inhibitReloadPopup();
            island.fireTakeover(island.takeoverKinds.notification, {
                icon: "refresh",
                app: "LOMO-SHELL",
                text: "Configuration reloaded"
            }, 2600);
        }
        function onReloadFailed(errorString) {
            Quickshell.inhibitReloadPopup();
            island.fireTakeover(island.takeoverKinds.notification, {
                icon: "close",
                app: "RELOAD FAILED",
                text: errorString || "Check journalctl --user -u lomo-shell"
            }, 6000);
        }
    }

    // --- Click-through Paper / Reading Filter Overlay (per screen) ---
    Variants {
        model: Quickshell.screens
        delegate: PanelWindow {
            required property var modelData
            screen: modelData
            visible: island.display.paperMode
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "lomo-paper-filter"
            exclusionMode: ExclusionMode.Ignore
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"
            mask: Region {}

            Rectangle {
                anchors.fill: parent
                color: island.display.paperStyle === "eink"
                    ? Qt.rgba(0.86, 0.86, 0.84, 0.14 + island.display.paperStrength * 0.22)
                    : Qt.rgba(0.95, 0.84, 0.64, 0.10 + island.display.paperStrength * 0.24)
            }
        }
    }
}
