// Window boxes: the band above every window, drawn like the screen frame (see
// docs/notch-ui-kit.md, "Window box"). The ring around the window is Niri's own border
// (a window-rule that `lomo-ctl theme apply` writes into niri/lomo/colors.kdl); this file
// draws the rest: one click-through overlay per output with a `NotchWindowBand` over each
// window, fed by the daemon snapshot: a floating window's `layout` (its rectangle), a
// tiled one's `tile` (column, row, size), from which `updateTiles` rebuilds the rectangle.
//
// The band is a separate surface, so it cannot follow a moving window; it hides instead
// (instantly) and fades back in once everything is still. One rule for all behaviours: while
// anything happens to any window, EVERY band is hidden, and they return together:
//   - while Super+Shift or Super+left / right mouse button is held (the daemon reports the
//     held modifiers from evdev, `modifiers` messages), and 500ms after release;
//   - while any window's rectangle is changing, and for a settle time after the last change
//     (any move or resize, whoever asked; a view scroll moves every tiled window);
//   - for 500ms after the active workspace changed, while Niri slides the whole workspace;
//   - while the overview is open.
// A hidden band also stops taking the pointer, so it never gets in the way of the gesture
// that hid it. Niri's ring is never hidden.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../uikit/qml"

Scope {
    id: boxes

    // NotchTheme of the island (the band is the notch's surface colour).
    required property var theme
    property var windows: []
    property var workspaces: []
    property int focusedId: -1
    property bool overviewOpen: false
    // {"super", "shift", "mouseLeft", "mouseRight"} from the daemon.
    property var modifiers: ({})
    // The open notch, on the screen that carries it: centred, `notchWidth` wide, from the
    // top of the output down to `notchBottom`. A band under it is hidden: the bands are a
    // separate layer surface, and where they overlap the notch they must not be drawn over it.
    property var notchScreen: null
    property real notchWidth: 0
    property real notchBottom: 0

    // One NDJSON command line for the daemon (close, resize, fullscreen).
    signal command(string line)

    // The band sits above the window, with the lines in its right corner.
    readonly property bool atTop: true
    readonly property bool atRight: true
    readonly property real bandHeight: 16
    // The band returns by rising out of the window's edge with a small overshoot (a spring,
    // like Niri's own curve) while it fades in a little quicker than it moves.
    readonly property int riseMs: 360
    readonly property int fadeInMs: 200
    // It leaves in a blink (a window is already moving by then), sinking toward the window.
    readonly property int fadeOutMs: 70
    readonly property real sinkPx: 10
    // How far an unfocused window's ring and band sit from the notch surface toward the
    // foreground (solid, never transparent: the pieces of a band overlap each other and the
    // ring). The same number as `UNFOCUSED_RING_TONE` in targets/mod.rs.
    readonly property real unfocusedTone: 0.10

    readonly property bool comboHeld: !!modifiers.super
        && (!!modifiers.shift || !!modifiers.mouseLeft || !!modifiers.mouseRight)

    // One rule for every behaviour: while ANYTHING is happening to ANY window, every band is
    // hidden, and they all come back together once things are still. Positions of tiled
    // windows are a model of what Niri does (see below), so the less the bands try to follow
    // a gesture or an animation, the fewer wrong frames there are to see. "Happening" is:
    //   - a window's rectangle changed (move, resize, a view scroll, a window opening or
    //     closing, a window dragged by Super+mouse), until `movingIds` settles;
    //   - a workspace switch (`wsMoving`) or the overview;
    //   - Super + Shift / mouse button held, and a moment after release while the dropped
    //     window settles (`comboCooling`).
    property var movingIds: ({})
    property bool wsMoving: false
    readonly property bool anyMoving: Object.keys(movingIds).length > 0
    property bool comboCooling: false
    Timer {
        id: comboCoolTimer
        interval: 500
        onTriggered: { boxes.comboCooling = false; calibrateTimer.restart(); }
    }
    onComboHeldChanged: {
        if (comboHeld) { comboCooling = true; comboCoolTimer.stop(); }
        else comboCoolTimer.restart();
    }
    // Hidden ahead of the action, not after it: Niri starts animating the moment a key or a
    // click lands, and the geometry reaches the shell a few frames later, so a band that
    // waited for it would be seen sliding. Every action on a window is a Super combination or
    // a click on a band line, so those two hide the bands at once (no fade); the geometry
    // detection above stays as the net for everything else.
    readonly property bool superHeld: !!modifiers.super
    property bool actionHidden: false
    readonly property bool snapHide: superHeld || actionHidden
    Timer { id: actionTimer; interval: 400; onTriggered: boxes.actionHidden = false }
    function hideForAction() { actionHidden = true; actionTimer.restart(); }
    readonly property bool settled: !(anyMoving || wsMoving || comboHeld || comboCooling || overviewOpen || snapHide)
    // Before the bands come back, one quick check of where the active tile really is (the
    // calibration below, accepted on the first reading: nothing is moving any more). They
    // return as soon as it answers, or after `verifyMaxMs` if it does not.
    property bool verifying: false
    readonly property int verifyMaxMs: 250
    Timer { id: verifyTimer; interval: boxes.verifyMaxMs; onTriggered: boxes.verifying = false }
    onSettledChanged: {
        if (!settled) { verifying = false; verifyTimer.stop(); return; }
        if (RuntimeMode.preview) return;
        verifying = true;
        verifyTimer.restart();
        calibrate();
    }
    readonly property bool allHidden: !settled || verifying

    // ---- Tiled windows: where Niri puts them ----
    // Niri 26.04 reports no screen position for a tiled window, only its column, row and
    // tile size, so the position is rebuilt here from the layout rules. Columns sit side by
    // side, `gap` apart; the view scrolls so the active column is fully visible and not
    // otherwise (`center-focused-column "never"`): focusing a column that is cut off moves
    // the view the least that shows it, with a `gap` margin. Niri keeps the view relative
    // to the active column, so adding, closing or resizing a column elsewhere never moves
    // it. A column's top is the working-area top plus `gap`, then the tiles above it.
    // Without a first observation the view starts at the leftmost column.
    readonly property real gap: 16
    // The notch's exclusive zone: the strip Niri keeps free at the top of every output.
    property real workTop: 42
    property var tiledRects: ({})
    property var viewState: ({})

    function updateTiles() {
        const rects = {};
        const state = {};
        for (const ws of workspaces) {
            const screen = Quickshell.screens.find(s => s.name === ws.output);
            if (!screen) continue;
            const cols = {};
            const tiles = [];
            let activeWin = null;
            for (const w of windows) {
                if (!w.tile || w.workspaceId !== ws.id) continue;
                (cols[w.tile.col] = cols[w.tile.col] || []).push(w);
                tiles.push(w);
                if (w.id === ws.activeWindowId) activeWin = w;
            }
            const colNums = Object.keys(cols).map(Number).sort((a, b) => a - b);
            if (colNums.length === 0) continue;
            // The workspace's active window can be a floating one (focus is on it), but Niri
            // keeps the active column of the scrolling layout: go back to the last active
            // tiled window that still exists, with the view position it had, rather than snap
            // to the first column. A window opens as a tiled column first and floats a moment
            // later (a rule or `lomo-float`), so the newest entry can be a window that is gone
            // by then: the history reaches back past it.
            const prev = viewState[ws.id];
            let restored = null;
            if (!activeWin && prev) {
                for (const e of [{ id: prev.activeId, sx: prev.sx }].concat(prev.history)) {
                    const w = tiles.find(t => t.id === e.id);
                    if (w) { activeWin = w; restored = e; break; }
                }
            }
            if (!activeWin) activeWin = cols[colNums[0]][0];

            // Column left edges in workspace space, and the active column.
            const left = {};
            let x = 0;
            for (const c of colNums) { left[c] = x; x += cols[c][0].tile.w + gap; }
            const ac = activeWin.tile.col;
            const aw = activeWin.tile.w;

            // Where the active column sits on screen.
            let sx = left[ac];
            let history = prev ? prev.history : [];
            if (restored) {
                sx = restored.sx;
            } else if (prev && prev.activeId === activeWin.id) {
                sx = prev.sx;
            } else if (prev) {
                history = [{ id: prev.activeId, sx: prev.sx }].concat(history).slice(0, viewHistoryDepth);
                // The view stays put; the new active column lands where it falls.
                const before = windows.find(w => w.id === prev.activeId && w.tile && w.workspaceId === ws.id);
                sx = before ? left[ac] - (left[before.tile.col] - prev.sx) : prev.sx;
            }
            const pad = Math.min((screen.width - aw) / 2, gap);
            if (sx < pad) sx = pad;
            else if (sx + aw > screen.width - pad) sx = screen.width - pad - aw;
            state[ws.id] = { activeId: activeWin.id, sx: sx, history: history };

            const view = left[ac] - sx;
            for (const c of colNums) {
                let y = workTop + gap;
                for (const w of cols[c].slice().sort((a, b) => a.tile.row - b.tile.row)) {
                    const t = w.tile;
                    rects[w.id] = {
                        x: left[c] - view + t.ring,
                        y: y + t.ring,
                        w: t.w - 2 * t.ring,
                        h: t.h - 2 * t.ring,
                        ring: t.ring
                    };
                    y += t.h + gap;
                }
            }
        }
        viewState = state;
        tiledRects = rects;
    }

    // A window's rectangle on its output: reported (floating) or rebuilt (tiled).
    function layoutOf(w) {
        return w.layout || tiledRects[w.id] || null;
    }

    // ---- Movement detection, from the snapshots themselves ----
    property var prevRects: ({})
    property string prevActive: ""
    readonly property int floatingSettleMs: 200
    readonly property int tiledSettleMs: 380
    readonly property int resizeSettleMs: 650
    Timer { id: moveTimer; interval: boxes.floatingSettleMs; onTriggered: boxes.movingIds = ({}) }
    Timer { id: wsTimer; interval: 500; onTriggered: boxes.wsMoving = false }

    // A rectangle as a comparable string, in tenths of a pixel; the size is its last two numbers.
    function rectKey(l) { return [l.x, l.y, l.w, l.h].map(v => Math.round(v * 10)).join(","); }

    function rememberRects() {
        const next = {};
        for (const w of windows) {
            const l = layoutOf(w);
            if (l) next[w.id] = rectKey(l);
        }
        prevRects = next;
    }

    function detectMoves() {
        const next = {};
        const moved = {};
        let any = false;
        let tiledMoved = false;
        let resized = false;
        for (const w of windows) {
            const l = layoutOf(w);
            if (!l) continue;
            const key = rectKey(l);
            next[w.id] = key;
            const before = prevRects[w.id];
            if (before !== undefined && before !== key) {
                moved[w.id] = true;
                any = true;
                if (!w.floating) tiledMoved = true;
                // The size is the last two numbers of the key.
                if (before.split(",").slice(2).join(",") !== key.split(",").slice(2).join(",")) resized = true;
            }
        }
        // A window that opens or closes is movement before any rectangle has changed: Niri
        // starts sliding the other columns as it maps, so waiting for their new rectangles
        // would leave the bands up for a few frames of the animation.
        if (Object.keys(prevRects).length > 0) {
            for (const id of Object.keys(next)) {
                if (prevRects[id] === undefined) { moved[id] = true; any = true; tiledMoved = true; resized = true; }
            }
            for (const id of Object.keys(prevRects)) {
                if (next[id] === undefined) { moved[id] = true; any = true; tiledMoved = true; resized = true; }
            }
        }
        prevRects = next;
        if (any) {
            movingIds = Object.assign({}, movingIds, moved);
            // A resize or a view scroll is a spring that takes longer to settle than a move.
            moveTimer.interval = resized ? resizeSettleMs : tiledMoved ? tiledSettleMs : floatingSettleMs;
            moveTimer.restart();
        }
    }

    // A snapshot sets `workspaces` and `windows` one after the other. Rebuilding between the
    // two sees a new active window that is not in the old list (or the reverse), and the view
    // position it would store from that state taints every later one; so both handlers defer
    // to one rebuild (`Qt.callLater` coalesces) that sees the pair complete.
    function refresh() {
        updateTiles();
        detectMoves();
        calibrateTimer.restart();
    }

    onWindowsChanged: Qt.callLater(refresh)

    onWorkspacesChanged: {
        Qt.callLater(refresh);
        const key = workspaces.filter(w => w.active).map(w => w.id).sort().join(",");
        if (prevActive !== "" && key !== prevActive) {
            wsMoving = true;
            wsTimer.restart();
        }
        prevActive = key;
    }


    // ---- Calibration: where Niri really put the active column ----
    // The model above follows Niri's rules, but a few things move a column that no snapshot
    // explains (a resize that drags the left edge, a touchpad scroll, a first look at a
    // workspace). So once the windows have settled, one row through the top of the active
    // tile's ring is read off the screen (`lomo-rowscan`: the ring is the notch surface
    // colour, so each visible tile is one run of it), and the model's position for the active
    // column is replaced by what was measured. Nothing is changed when no run of the tile's
    // width is found (a window in front, a dimmed window, a preview).
    readonly property int calibrateDelayMs: resizeSettleMs + 60
    // `lomo-rowscan` arguments: per-channel colour tolerance, shortest run reported (px).
    readonly property int scanTolerance: 14
    readonly property int scanMinRun: 40
    // How many past active columns a workspace remembers (see `updateTiles`).
    readonly property int viewHistoryDepth: 6
    property var pendingFix: ({})
    Timer { id: recheckTimer; interval: 250; onTriggered: boxes.calibrate() }
    property var scanQueue: []
    property var scanJob: null
    Timer { id: calibrateTimer; interval: boxes.calibrateDelayMs; onTriggered: boxes.calibrate() }

    function surfaceHex() {
        const s = String(theme.bg);
        return s.length === 9 ? s.slice(3) : s.slice(1);
    }

    function calibrate() {
        if (RuntimeMode.preview) return;
        const jobs = [];
        for (const ws of workspaces) {
            if (!ws.active) continue;
            const screen = Quickshell.screens.find(s => s.name === ws.output);
            const st = viewState[ws.id];
            if (!screen || !st) continue;
            const active = windows.find(w => w.id === st.activeId && w.tile);
            if (active) jobs.push({ ws: ws.id, screen: screen, tileW: active.tile.w, predicted: st.sx });
        }
        scanQueue = jobs;
        nextScan();
    }

    function nextScan() {
        if (scanner.running) return;
        if (scanQueue.length === 0) { verifying = false; return; }
        scanJob = scanQueue[0];
        scanQueue = scanQueue.slice(1);
        const j = scanJob;
        scanner.command = [Quickshell.env("HOME") + "/.local/bin/lomo-rowscan",
            String(j.screen.x), String(j.screen.y + workTop + gap + 2), String(j.screen.width),
            surfaceHex(), String(scanTolerance), String(scanMinRun)];
        scanner.running = true;
    }

    function applyScan(text) {
        const j = scanJob;
        scanJob = null;
        if (j) {
            let best = null;
            for (const line of text.split("\n")) {
                const p = line.trim().split(" ");
                if (p.length !== 2) continue;
                const x0 = Number(p[0]), x1 = Number(p[1]);
                // The run is the tile less its two rounded corners, or the whole tile and a
                // little more while the band is up (its corner wedges join the ring). Other
                // columns of nearly the same width pass this test too: the one closest to
                // where the model expects the active column is taken.
                if (x1 - x0 > j.tileW + 6 || x1 - x0 < j.tileW - 24) continue;
                const left = (x0 + x1) / 2 - j.tileW / 2;
                if (best === null || Math.abs(left - j.predicted) < Math.abs(best - j.predicted)) best = left;
            }
            const st = viewState[j.ws];
            if (best !== null && st && Math.abs(best - st.sx) > 1.5) {
                // Act on a correction only when two scans in a row agree: a window still
                // animating gives a different answer every time.
                // While the bands wait to return (`verifying`) nothing is moving, so the
                // first reading is taken.
                const seen = pendingFix[j.ws];
                if (verifying || (seen !== undefined && Math.abs(seen - best) < 1)) {
                    const next = Object.assign({}, viewState);
                    next[j.ws] = { activeId: st.activeId, sx: best, history: st.history };
                    viewState = next;
                    delete pendingFix[j.ws];
                    updateTiles();
                    // A correction is not a movement: remember the new rectangles instead
                    // of letting `detectMoves` hide the bands again for it.
                    if (verifying) rememberRects(); else detectMoves();
                } else {
                    pendingFix[j.ws] = best;
                    recheckTimer.restart();
                }
            } else {
                delete pendingFix[j.ws];
            }
        }
        if (scanQueue.length === 0) verifying = false;
        nextScan();
    }

    // What Mod+F runs: the focused window to full width, or back to half.
    Process {
        id: maximizer
        command: ["lomo-ctl", "window", "maximize"]
    }

    Process {
        id: scanner
        stdout: StdioCollector { onStreamFinished: boxes.applyScan(text) }
    }

    Variants {
        model: Quickshell.screens

        delegate: PanelWindow {
            id: overlay

            required property var modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusiveZone: -1
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "lomo-shell-window-boxes"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            color: "transparent"

            // Only the focused window's band takes the pointer, and only while it is shown;
            // the rest passes through. It overlaps the ring by 2px: no gap between window
            // and band where the pointer would land on the window behind and
            // (focus-follows-mouse) steal focus.
            mask: Region { item: maskItem }

            readonly property real dpr: modelData.devicePixelRatio

            // Windows on this output's active workspaces, as plain rectangles of
            // the window itself (inside Niri's border), plus the border's width.
            readonly property var boxList: {
                const active = {};
                for (const ws of boxes.workspaces) {
                    if (ws.active && ws.output === overlay.modelData.name) active[ws.id] = true;
                }
                const list = [];
                const rebuilt = boxes.tiledRects; // re-evaluate when a tiled position is rebuilt
                for (const w of boxes.windows) {
                    const l = w.floating ? w.layout : rebuilt[w.id];
                    if (!l || !active[w.workspaceId]) continue;
                    // A fullscreen window has no frame.
                    if (l.w + 2 * l.ring >= overlay.modelData.width - 1
                            && l.h + 2 * l.ring >= overlay.modelData.height - 1) continue;
                    // A column scrolled out of view has nothing to frame.
                    if (l.x + l.w + l.ring <= 0 || l.x - l.ring >= overlay.modelData.width) continue;
                    list.push({
                        id: w.id,
                        x: l.x,
                        y: l.y,
                        w: l.w,
                        h: l.h,
                        ring: l.ring,
                        floating: w.floating,
                        focused: w.id === boxes.focusedId
                    });
                }
                return list;
            }
            readonly property var focusedBox: boxList.find(b => b.focused) || null
            // The focused band takes the pointer only while it is visible.
            readonly property bool bandLive: focusedBox !== null && !boxes.allHidden

            // Stable list of window ids: delegates are kept while a window moves, so hover
            // and tooltip state survive and nothing is rebuilt per layout event.
            property var boxIds: []
            property string boxIdsKey: ""
            onBoxListChanged: {
                const ids = boxList.map(b => b.id);
                const k = ids.join(",");
                if (k !== boxIdsKey) {
                    boxIdsKey = k;
                    boxIds = ids;
                }
            }

            Item {
                id: maskItem
                visible: overlay.bandLive
                x: overlay.focusedBox ? overlay.focusedBox.x - overlay.focusedBox.ring : 0
                y: overlay.focusedBox ? (boxes.atTop
                        ? overlay.focusedBox.y - overlay.focusedBox.ring - boxes.bandHeight
                        : overlay.focusedBox.y + overlay.focusedBox.h + overlay.focusedBox.ring - 2) : 0
                width: overlay.focusedBox ? overlay.focusedBox.w + 2 * overlay.focusedBox.ring : 0
                height: boxes.bandHeight + 2
            }

            Item {
                anchors.fill: parent

                Repeater {
                    model: overlay.boxIds

                    delegate: Item {
                        id: box
                        required property var modelData
                        readonly property var b: overlay.boxList.find(x => x.id === modelData) || null
                        visible: b !== null
                        readonly property real ring: b ? b.ring : 0
                        readonly property bool focused: b !== null && b.focused

                        // The tile (window + ring), edges snapped to physical pixels like Niri's
                        // own, so the band never overhangs the ring by a fractional pixel.
                        function snapToPixel(v) { return Math.round(v * overlay.dpr) / overlay.dpr; }
                        readonly property real tileX: b ? snapToPixel(b.x - ring) : 0
                        readonly property real tileY: b ? snapToPixel(b.y - ring) : 0
                        readonly property real tileW: b ? snapToPixel(b.x + b.w + ring) - tileX : 0
                        readonly property real tileH: b ? snapToPixel(b.y + b.h + ring) - tileY : 0
                        // Half and full width, as Niri sizes them: a floating window against the
                        // output, a tiled one against the output minus its gaps (two columns of
                        // half width sit in three gaps).
                        readonly property bool tiled: b !== null && !b.floating
                        readonly property real fullTileW: overlay.modelData.width - (tiled ? 2 * boxes.gap : 0)
                        // Niri applies the 50% to the window and adds the border around it
                        // (744 + 2 * 4 = 752 on a 1536 output), so a tiled tile is `2 * ring` wider.
                        readonly property real halfTileW: tiled ? (overlay.modelData.width - 3 * boxes.gap) / 2 + 2 * ring : overlay.modelData.width / 2
                        readonly property bool isHalf: Math.abs(tileW - halfTileW) < 8
                        readonly property bool isFull: tileW >= fullTileW - 8

                        // A floating window sits above the tiled ones, and the band showing a
                        // tooltip above all: the overlay is one surface, so this is plain z order.
                        z: (b !== null && b.floating ? 10 : 0) + (band.tipShown ? 100 : 0)

                        // A tiled band under a floating window would be drawn over it.
                        readonly property bool covered: {
                            if (b === null || b.floating) return false;
                            const top = tileY - boxes.bandHeight;
                            for (const o of overlay.boxList) {
                                if (!o.floating) continue;
                                if (o.x - o.ring < tileX + tileW && o.x + o.w + o.ring > tileX
                                        && o.y - o.ring < tileY + 1 && o.y + o.h + o.ring > top) return true;
                            }
                            return false;
                        }

                        // Hidden while its window moves or is being moved; the return fades in.
                        // A band reaching into the open notch's rectangle is hidden.
                        readonly property bool underNotch: {
                            if (b === null || boxes.notchScreen === null
                                    || overlay.modelData.name !== boxes.notchScreen.name) return false;
                            const half = boxes.notchWidth / 2;
                            const mid = overlay.modelData.width / 2;
                            return tileY - boxes.bandHeight < boxes.notchBottom
                                && tileX < mid + half && tileX + tileW > mid - half;
                        }
                        readonly property bool shown: !boxes.allHidden && !covered && !underNotch
                        // An unfocused window's ring and band are a solid, slightly greyer tone
                        // (`surface` below, the ring's `UNFOCUSED_RING_TONE` in targets/mod.rs).
                        // Never an opacity less than 1: translucent layers that overlap stack
                        // into dark hairlines.
                        opacity: shown ? 1.0 : 0
                        Behavior on opacity {
                            NumberAnimation {
                                duration: box.shown ? boxes.fadeInMs : (boxes.snapHide ? 0 : boxes.fadeOutMs)
                                easing.type: box.shown ? Easing.OutCubic : Easing.InOutQuad
                            }
                        }
                        y: shown ? 0 : (boxes.atTop ? boxes.sinkPx : -boxes.sinkPx)
                        Behavior on y {
                            NumberAnimation {
                                duration: box.shown ? boxes.riseMs : (boxes.snapHide ? 0 : boxes.fadeOutMs)
                                easing.type: box.shown ? Easing.OutBack : Easing.InCubic
                                easing.overshoot: 1.8
                            }
                        }

                        NotchWindowBand {
                            id: band
                            theme: boxes.theme
                            surface: box.focused ? boxes.theme.bg
                                : boxes.theme.mixColors(boxes.theme.bg, boxes.theme.fg, boxes.unfocusedTone)
                            x: box.tileX
                            y: boxes.atTop ? box.tileY - boxes.bandHeight : box.tileY + box.tileH - 1
                            width: box.tileW
                            bandHeight: boxes.bandHeight
                            ringWidth: box.ring
                            atTop: boxes.atTop
                            atRight: boxes.atRight
                            focused: box.focused
                            shown: box.shown
                            half: box.isHalf
                            full: box.isFull
                            onCloseRequested: {
                                boxes.hideForAction();
                                boxes.command(JSON.stringify({ type: "closeWindow", id: box.modelData }) + "\n");
                            }
                            // The band shows on the focused window only, so Mod+F's own command
                            // acts on this one: tiled windows get Niri's maximize-column, which
                            // a plain width change cannot undo.
                            onResizeRequested: {
                                boxes.hideForAction();
                                maximizer.running = true;
                            }
                            onFullscreenRequested: {
                                boxes.hideForAction();
                                boxes.command(JSON.stringify({ type: "fullscreenWindow", id: box.modelData }) + "\n");
                            }
                        }
                    }
                }
            }
        }
    }
}
