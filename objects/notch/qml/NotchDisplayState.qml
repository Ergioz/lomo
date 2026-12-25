// Night Mode (wl-gammarelay-rs live DBus with wlsunset fallback) and Paper /
// Reading Filter state. Owns the schedule evaluation, the gamma sync
// processes and the daemon round-trip (`displayStateGet` / `displayStateSet`).
// Island instantiates one and passes it down to the theme panel.
import QtQuick
import Quickshell.Io
import "../../uikit/qml"

Item {
    id: root

    // Daemon command sender (`root.sendDaemonCommand` in shell.qml).
    property var sendCommand: null

    property bool nightMode: false
    property int nightKelvin: 3800
    property real nightGamma: 0.92
    property bool scheduleAuto: false
    property string scheduleStart: "18:30"
    property string scheduleEnd: "07:00"
    property bool paperMode: false
    property string paperStyle: "warm"
    property real paperStrength: 0.65

    // Schedule window evaluation (handles overnight wraps like 18:30..07:00).
    function parseNightMinutes(str) {
        if (!str || typeof str !== "string") return -1;
        const parts = str.split(":");
        if (parts.length !== 2) return -1;
        const h = parseInt(parts[0], 10);
        const m = parseInt(parts[1], 10);
        if (isNaN(h) || isNaN(m) || h < 0 || h > 23 || m < 0 || m > 59) return -1;
        return h * 60 + m;
    }

    function computeNightScheduleActive() {
        const startMin = parseNightMinutes(scheduleStart);
        const endMin = parseNightMinutes(scheduleEnd);
        if (startMin < 0 || endMin < 0 || startMin === endMin) return true;
        const now = new Date();
        const curMin = now.getHours() * 60 + now.getMinutes();
        if (startMin < endMin) {
            return curMin >= startMin && curMin < endMin;
        }
        return curMin >= startMin || curMin < endMin;
    }

    property bool nightScheduleActive: computeNightScheduleActive()
    readonly property bool nightEffectActive: nightMode && (!scheduleAuto || nightScheduleActive)
    readonly property int effectiveNightKelvin: nightEffectActive
        ? Math.max(1000, Math.min(10000, Math.round(nightKelvin)))
        : 6500
    readonly property real effectiveNightGamma: nightEffectActive
        ? Math.max(0.1, Math.min(2.0, nightGamma))
        : 1.0

    onEffectiveNightKelvinChanged: scheduleGammaSync()
    onEffectiveNightGammaChanged: scheduleGammaSync()

    // Periodic 30s schedule check while Auto Schedule is active.
    Timer {
        id: nightScheduleTimer
        interval: 30000
        repeat: true
        running: root.nightMode && root.scheduleAuto
        onTriggered: {
            const active = root.computeNightScheduleActive();
            if (active !== root.nightScheduleActive) {
                root.nightScheduleActive = active;
            }
        }
    }

    // Persistent wl-gammarelay-rs daemon: enables instant zero-flash Kelvin/Gamma
    // updates over DBus without ever restarting the Wayland gamma controller.
    // Falls back cleanly to wlsunset only if wl-gammarelay-rs is unavailable or exits.
    property bool gammaRelayFailed: false
    // The saved display state has arrived from the daemon (or the user changed it): only
    // then is `nightMode` and what follows from it worth sending to the gamma relay.
    property bool stateKnown: false

    // At login the daemon or the gamma relay may not be ready when the one `displayStateGet` sent
    // on connect goes out, so a Night Mode left on at shutdown showed as off until the first panel
    // open asked again. Ask every second until the saved state has arrived, then apply it once
    // more after the outputs have settled.
    Timer {
        interval: 1000
        repeat: true
        running: !root.stateKnown && !RuntimeMode.preview && root.sendCommand !== null
        onTriggered: root.sendCommand(JSON.stringify({ type: "displayStateGet" }) + "\n")
    }

    Timer {
        id: startupReapplyTimer
        interval: 2500
        onTriggered: root.scheduleGammaSync()
    }

    onStateKnownChanged: if (stateKnown && !RuntimeMode.preview) startupReapplyTimer.restart()
    property bool gammaSyncPending: false
    property bool gammaSyncDirty: false
    property int gammaStartupRetries: 0
    property var gammaSyncCommand: []

    Process {
        id: gammaRelayProc
        // The relay must outlive this shell instance: as a child of the shell it died on every
        // hot reload (the old instance stopping it after the new one had already found it
        // running), leaving no relay and Night Mode silently off. So it runs as a transient
        // user unit and this probe only makes sure one exists. Exit 3 = a relay owns the DBus
        // name: reuse it, and never fall back to wlsunset next to it.
        command: ["sh", "-c",
            "command -v wl-gammarelay-rs >/dev/null 2>&1 || exit 127; "
            + "has() { busctl --user get-property rs.wl-gammarelay / rs.wl.gammarelay Temperature >/dev/null 2>&1; }; "
            + "has && exit 3; "
            + "systemd-run --user --quiet --collect --unit=lomo-gammarelay "
            + "--setenv=WAYLAND_DISPLAY=\"$WAYLAND_DISPLAY\" wl-gammarelay-rs run >/dev/null 2>&1; "
            + "for i in 1 2 3 4 5 6 7 8 9 10; do has && exit 3; sleep 0.2; done; exit 127"]
        // Never in preview: the UI kit gallery runs this same file next to the live shell,
        // and its sample state (Night Mode off) would otherwise be pushed into the real
        // relay every time the gallery loads or reloads, switching the user's Night Mode off.
        running: !root.gammaRelayFailed && !RuntimeMode.preview
        onExited: (code, status) => {
            if (code === 3) {
                // Keep `gammaSyncDirty`: an update queued while this probe ran (the daemon's
                // saved state arriving) must not be dropped, or Night Mode stays off after a reload.
                gammaApplyTimer.restart();
                return;
            }
            root.gammaRelayFailed = true;
        }
    }

    Process {
        id: gammaSyncProc
        command: root.gammaSyncCommand
        running: root.gammaSyncPending
        onExited: (code, status) => {
            root.gammaSyncPending = false;
            if (root.gammaRelayFailed) return;
            if (code !== 0 && root.gammaStartupRetries < 4) {
                root.gammaStartupRetries += 1;
                gammaRetryTimer.restart();
                return;
            }
            if (code === 0) root.gammaStartupRetries = 0;
            if (root.gammaSyncDirty) {
                root.gammaSyncDirty = false;
                gammaApplyTimer.restart();
            }
        }
    }

    Timer {
        id: gammaApplyTimer
        interval: 25
        onTriggered: {
            // Until the daemon's saved state has arrived this instance only holds defaults
            // (Night Mode off): applying them after a reload would flash the screen back to
            // 6500K, and race the real state.
            if (RuntimeMode.preview || root.gammaRelayFailed || !root.stateKnown) return;
            if (root.gammaSyncPending) {
                root.gammaSyncDirty = true;
                return;
            }
            const k = String(root.effectiveNightKelvin);
            const g = root.effectiveNightGamma.toFixed(2);
            root.gammaSyncCommand = [
                "sh", "-c",
                "busctl --user set-property rs.wl-gammarelay / rs.wl.gammarelay Temperature q \"$1\" && busctl --user set-property rs.wl-gammarelay / rs.wl.gammarelay Gamma d \"$2\"",
                "--", k, g
            ];
            root.gammaSyncPending = true;
        }
    }

    Timer {
        id: gammaRetryTimer
        interval: 350
        onTriggered: {
            if (!root.gammaRelayFailed) gammaApplyTimer.restart();
        }
    }

    function scheduleGammaSync() {
        if (gammaRelayFailed) return;
        gammaApplyTimer.restart();
    }

    // Fallback wlsunset daemon: active ONLY when wl-gammarelay-rs failed to start
    // (e.g. before the user runs `nixos-rebuild switch`), with a 600ms settle timer.
    readonly property var wlsunsetCommand: scheduleAuto
        ? ["wlsunset", "-S", scheduleEnd, "-s", scheduleStart, "-t", String(nightKelvin), "-T", "6500", "-g", nightGamma.toFixed(2)]
        : ["wlsunset", "-t", String(nightKelvin), "-T", String(nightKelvin + 1), "-g", nightGamma.toFixed(2)]

    // Keep `nightLightProc.running` purely declarative so restarting wlsunset
    // on parameter edits never breaks the reactive binding.
    property bool wlsunsetRestarting: false

    Process {
        id: nightLightProc
        command: root.wlsunsetCommand
        running: root.gammaRelayFailed && root.nightMode && !root.wlsunsetRestarting && !RuntimeMode.preview
    }

    Timer {
        id: wlsunsetRestartTimer
        interval: 600
        onTriggered: {
            if (!root.gammaRelayFailed || !root.nightMode) return;
            root.wlsunsetRestarting = true;
            wlsunsetResumeTimer.restart();
        }
    }

    Timer {
        id: wlsunsetResumeTimer
        interval: 40
        onTriggered: root.wlsunsetRestarting = false
    }

    function onDisplayState(reply) {
        stateKnown = true;
        if (reply.nightMode !== undefined) nightMode = !!reply.nightMode;
        if (reply.kelvin !== undefined) nightKelvin = reply.kelvin;
        if (reply.gamma !== undefined) nightGamma = reply.gamma;
        if (reply.scheduleAuto !== undefined) scheduleAuto = !!reply.scheduleAuto;
        if (reply.startTime) scheduleStart = reply.startTime;
        if (reply.endTime) scheduleEnd = reply.endTime;
        if (reply.paperMode !== undefined) paperMode = !!reply.paperMode;
        if (reply.paperStyle) paperStyle = reply.paperStyle;
        if (reply.paperStrength !== undefined) paperStrength = reply.paperStrength;
        nightScheduleActive = computeNightScheduleActive();
        if (gammaRelayFailed) {
            if (nightMode) wlsunsetRestartTimer.restart();
        } else {
            scheduleGammaSync();
        }
    }

    function updateDisplayState(patch) {
        stateKnown = true;
        let needsNightUpdate = false;
        if (patch.nightMode !== undefined) {
            nightMode = !!patch.nightMode;
            needsNightUpdate = true;
        }
        if (patch.nightKelvin !== undefined && patch.nightKelvin !== nightKelvin) {
            nightKelvin = patch.nightKelvin;
            needsNightUpdate = true;
        }
        if (patch.nightGamma !== undefined && Math.abs(patch.nightGamma - nightGamma) > 0.005) {
            nightGamma = patch.nightGamma;
            needsNightUpdate = true;
        }
        if (patch.scheduleAuto !== undefined && patch.scheduleAuto !== scheduleAuto) {
            scheduleAuto = !!patch.scheduleAuto;
            needsNightUpdate = true;
        }
        if (patch.scheduleStart !== undefined && patch.scheduleStart !== scheduleStart) {
            scheduleStart = patch.scheduleStart;
            needsNightUpdate = true;
        }
        if (patch.scheduleEnd !== undefined && patch.scheduleEnd !== scheduleEnd) {
            scheduleEnd = patch.scheduleEnd;
            needsNightUpdate = true;
        }
        if (patch.paperMode !== undefined) paperMode = !!patch.paperMode;
        if (patch.paperStyle !== undefined) paperStyle = patch.paperStyle;
        if (patch.paperStrength !== undefined) paperStrength = patch.paperStrength;

        if (needsNightUpdate) {
            nightScheduleActive = computeNightScheduleActive();
            if (gammaRelayFailed) {
                if (nightMode) wlsunsetRestartTimer.restart();
            } else {
                scheduleGammaSync();
            }
        }
        if (sendCommand) {
            sendCommand(JSON.stringify({
                type: "displayStateSet",
                nightMode: nightMode,
                kelvin: nightKelvin,
                gamma: nightGamma,
                scheduleAuto: scheduleAuto,
                startTime: scheduleStart,
                endTime: scheduleEnd,
                paperMode: paperMode,
                paperStyle: paperStyle,
                paperStrength: paperStrength
            }) + "\n");
        }
    }
}
