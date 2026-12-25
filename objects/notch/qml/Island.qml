// Apple-style Dynamic Island Notch (lomo-shell): anchored flush to the top
// screen frame with concave top ears and rounded bottom corners, rendered as a
// pure #000000 (dark) or #ffffff (light) silhouette via QtQuick.Shapes. All
// interior typography, icons, gradient workspace bars, takeovers, inline
// notices, and expanded panels adapt to the Active Theme with contrast tuned
// for both polarities.
//
// Idle layout: clock (HH:mm:ss) · media · theme · battery, with a minimal
// numberless gradient workspace bar strip along the bottom edge. Left-click
// opens/closes the corresponding panel (clock, media, theme, battery);
// right-click runs the widget's quick action. Transient takeovers
// (notifications, volume, brightness, focused title) swap the idle row without
// expanding, while inline notices fade out the other widgets and glide the
// owning widget to the right edge.
//
// Cross-file contracts:
//   - `clockSecondsText` ("HH:mm:ss") feeds the idle & active clock slot;
//     `clockText` ("HH:mm") feeds the compact lateral clock satellite.
//   - `NotchTheme` (`notchTheme`) is exposed to `shell.qml` (for ScreenFrame)
//     and passed to all child panels; Pipewire audio state/helpers are owned
//     here and passed to IslandBatteryPanel and IslandMediaPanel.
//   - `shell.qml` routes daemon replies directly to `clockPanel`,
//     `batteryPanel`, and `themePanel` via the public aliases exposed below.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Notifications
import "../notchbattery/qml"
import "../notchclock/qml"
import "../notchmedia/qml"
import "../notchtheme/qml"
import "../../uikit/qml"
import "../../uikit/qml/ui"

Item {
    id: island

    // --- Inputs from the shell.qml root context ---
    required property var theme
    required property var withAlpha
    property var workspaces: []
    property var windows: []
    property var focusedWindow: null
    property string clockText: ""
    property string clockSecondsText: ""
    property string dateText: ""
    property string mediaText: ""
    property var mediaPlayer: null
    property var pinnedPlayer: null
    property bool overviewOpen: false
    property var focusWorkspace: id => {}
    property var openTrayMenu: (item, iconItem) => {}
    // fn(line): write one NDJSON command to the daemon socket.
    property var sendCommand: null
    // Thickness of the perimeter screen frame that the notch connects to.
    property real frameThickness: 0

    // Direct references for shell.qml daemon reply routing and ScreenFrame sync.
    readonly property alias notchTheme: notchTheme
    readonly property alias clockPanel: clockPanel
    readonly property alias batteryPanel: batteryPanel
    readonly property alias themePanel: themePanel
    readonly property alias mediaPanel: mediaPanel

    // Emitted when the Power tab triggers Lock; shell.qml activates WlSessionLock.
    signal lockRequested()

    // Asymmetric motion curves: organic slight overshoot ONLY when growing,
    // crisp zero-bounce settle when shrinking or collapsing (prevents clipping
    // the bottom of shorter sub-views like Wi-Fi/Bluetooth).
    component NotchSpring: NumberAnimation {
        property bool growing: island.panelOpen
        duration: growing ? 370 : 270
        easing.type: Easing.Bezier
        easing.bezierCurve: growing
            ? [0.24, 1.06, 0.36, 1.0, 1.0, 1.0]
            : [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
    }

    // Damped companion curve for radii, margins, and normalized progress (0..1)
    // so values never overshoot into negative geometry.
    component NotchEase: NumberAnimation {
        duration: island.panelOpen ? 360 : 260
        easing.type: Easing.Bezier
        easing.bezierCurve: island.panelOpen
            ? [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            : [0.32, 0.0, 0.18, 1.0, 1.0, 1.0]
    }

    // Named state enums (avoid raw magic strings across handlers).
    readonly property var panels: ({
        none: "",
        clock: "clock",
        media: "media",
        battery: "battery",
        theme: "theme"
    })
    readonly property var takeoverKinds: ({
        title: "title",
        notification: "notification",
        volume: "volume",
        brightness: "brightness"
    })

    // Typography: Google Sans Flex text, Material Symbols icons (takeover row).
    readonly property string uiFontFamily: "Google Sans Flex"
    readonly property string iconFontFamily: "Material Symbols Rounded"

    NotchTheme {
        id: notchTheme
        sourceTheme: island.theme
        withAlpha: island.withAlpha
        uiFontFamily: island.uiFontFamily
    }

    // Animated notch surface (#000000 in dark mode, #ffffff in light mode)
    // and subtle expanded outline stroke.
    property color surfaceColor: notchTheme.bg
    property color strokeColor: island.panelOpen ? notchTheme.stroke : notchTheme.softClear
    Behavior on surfaceColor {
        ColorAnimation { duration: 240; easing.type: Easing.InOutQuad }
    }
    Behavior on strokeColor {
        ColorAnimation { duration: 200; easing.type: Easing.OutQuad }
    }

    // Night Mode / Paper Filter state, gamma processes and daemon sync.
    NotchDisplayState {
        id: displayState
        sendCommand: island.sendCommand
    }
    readonly property alias display: displayState

    // --- Notch state machine ---
    property string panelOwner: panels.none
    property string lastPanelOwner: panels.none
    property bool switchingPanels: false
    property int panelSwitchDir: 1
    readonly property bool panelOpen: panelOwner !== panels.none
    readonly property string effectivePanelOwner: panelOpen ? panelOwner : lastPanelOwner

    NotchAppMeta {
        id: appMeta
    }

    // Takeover state: transient events (volume, brightness, notifications,
    // focused window). `lastTakeover` keeps the previous payload visible
    // during the fade-out.
    property var takeover: null
    property var lastTakeover: ({ kind: "", icon: "", label: "", app: "", text: "", bar: false, value: 0 })
    readonly property bool tkActive: takeover !== null
    readonly property bool tkIsTitle: tkActive && takeover.kind === takeoverKinds.title

    // Two-phase animated inline notice: other slots fade out first, then the
    // owning widget glides smoothly to the right edge while the notice text
    // fades in on the left.
    property var inlineNotice: null
    property var lastInlineNotice: ({ slot: "", text: "", accent: false, wide: false })
    property bool inlineOthersHidden: false
    property bool inlineSlotShifted: false
    property bool inlineTextVisible: false
    readonly property bool inlineActive: inlineNotice !== null && !panelOpen && !tkActive

    // Live hardware state.
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery !== null
        && battery.ready && battery.isLaptopBattery && battery.isPresent
    readonly property int batteryPercent: hasBattery
        ? Math.round(battery.percentage * 100) : 0
    readonly property bool charging: hasBattery
        && battery.state === UPowerDeviceState.Charging

    // Visible workspaces: only occupied, focused, active, or urgent ones.
    // Hides Niri's trailing empty workspace(s) until the user switches to them.
    readonly property var visibleWorkspaces: {
        const out = [];
        for (let i = 0; i < workspaces.length; i++) {
            const ws = workspaces[i];
            if (ws.occupied === true || ws.focused === true || ws.active === true || ws.urgent === true) {
                out.push(ws);
            }
        }
        return out;
    }

    // --- Notch geometry (flush to top frame, concave top ears, rounded bottom) ---
    readonly property real targetEarRadius: panelOpen ? 16 : 12
    readonly property real targetBottomRadius: panelOpen ? 24 : 16
    readonly property real topStripMinWidth: topStrip.totalStripWidth + 12
    readonly property real idleBodyWidth: Math.max(
        topStripMinWidth,
        104,
        island.visibleWorkspaces.length * 16 + 20
    )
    TextMetrics {
        id: inlineNoticeMetrics
        font.family: island.uiFontFamily
        font.pixelSize: island.lastInlineNotice.wide ? 12 : 11
        font.weight: island.lastInlineNotice.wide ? Font.Medium : Font.DemiBold
        font.letterSpacing: island.lastInlineNotice.wide ? 0.2 : 1.3
        text: island.lastInlineNotice.text || ""
    }

    TextMetrics {
        id: tkAppNameMetrics
        font.family: island.uiFontFamily
        font.pixelSize: NotchMetrics.fontCaption
        font.weight: Font.DemiBold
        font.letterSpacing: 1.0
        text: island.lastTakeover.app || ""
    }

    TextMetrics {
        id: tkTitleMetrics
        font.family: island.uiFontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
        text: island.lastTakeover.text || ""
    }

    TextMetrics {
        id: tkFullAppMetrics
        font.family: island.uiFontFamily
        font.pixelSize: NotchMetrics.fontCaption
        font.weight: Font.DemiBold
        font.letterSpacing: 0.8
        text: island.lastTakeover.app || ""
    }

    TextMetrics {
        id: tkFullLabelMetrics
        font.family: island.uiFontFamily
        font.pixelSize: NotchMetrics.fontCaption
        font.weight: Font.DemiBold
        font.letterSpacing: 1
        text: island.lastTakeover.label || ""
    }

    TextMetrics {
        id: tkFullTextMetrics
        font.family: island.uiFontFamily
        font.pixelSize: 12
        text: island.lastTakeover.text || ""
    }

    readonly property real focusContentWidth: (island.lastTakeover.app ? Math.ceil(tkAppNameMetrics.advanceWidth) : 0)
        + (island.lastTakeover.app && island.lastTakeover.text ? 16 : 0)
        + (island.lastTakeover.text ? Math.ceil(tkTitleMetrics.advanceWidth) : 0)
    readonly property real titleTakeoverWidth: Math.min(
        320,
        Math.max(88, focusContentWidth + 54)
    )
    readonly property real fullTakeoverWidth: {
        const p = island.lastTakeover;
        let parts = 0;
        let w = 0;
        if (p.icon) { w += 18; parts++; }
        if (p.app) { w += Math.ceil(tkFullAppMetrics.advanceWidth); parts++; }
        if (p.label) { w += Math.ceil(tkFullLabelMetrics.advanceWidth); parts++; }
        if (p.text) { w += Math.ceil(tkFullTextMetrics.advanceWidth); parts++; }
        if (p.bar) { w += 100; parts++; }
        if (parts > 1) w += (parts - 1) * 10;
        return Math.min(340, Math.max(96, w + 36));
    }
    readonly property real inlineNoticeWidth: Math.min(
        320,
        Math.max(
            84,
            Math.ceil(inlineNoticeMetrics.advanceWidth) + topStrip.shiftedSlotWidth + 26
        )
    )
    // Single owner -> panel registry: adding a panel means one entry here.
    // Keys mirror `panels` values.
    readonly property var panelMap: ({
        "clock": clockPanel,
        "media": mediaPanel,
        "battery": batteryPanel,
        "theme": themePanel
    })

    function panelBodyWidthFor(owner) {
        const p = panelMap[owner];
        return p && p.preferredWidth !== undefined ? p.preferredWidth : 360;
    }

    function panelHeightFor(owner) {
        const p = panelMap[owner];
        return p && p.preferredHeight !== undefined ? p.preferredHeight : 382;
    }

    readonly property real targetBodyWidth: panelOpen
        ? panelBodyWidthFor(panelOwner)
        : tkIsTitle ? titleTakeoverWidth
        : tkActive ? fullTakeoverWidth
        : (inlineActive && inlineSlotShifted) ? inlineNoticeWidth
        : idleBodyWidth
    readonly property real targetHeight: panelOpen
        ? panelHeightFor(panelOwner)
        : 38

    property real animEarRadius: targetEarRadius
    property real animBottomRadius: targetBottomRadius
    property real animBodyWidth: targetBodyWidth
    property real animHeight: targetHeight
    property real panelProgress: panelOpen ? 1.0 : 0.0

    Behavior on animEarRadius { NotchEase {} }
    Behavior on animBottomRadius { NotchEase {} }
    Behavior on animBodyWidth {
        NotchSpring { growing: island.panelOpen && island.targetBodyWidth >= island.animBodyWidth }
    }
    Behavior on animHeight {
        NotchSpring { growing: island.panelOpen && island.targetHeight >= island.animHeight }
    }
    Behavior on panelProgress { NotchEase {} }

    anchors.top: parent.top
    anchors.topMargin: frameThickness
    anchors.horizontalCenter: parent.horizontalCenter

    width: animBodyWidth + 2 * animEarRadius
    height: animHeight

    // Overview (Mod+D): the notch fades out cleanly.
    opacity: overviewOpen ? 0 : 1
    enabled: !overviewOpen
    Behavior on opacity {
        NumberAnimation { duration: 220; easing.type: Easing.OutQuad }
    }

    function openPanel(owner, tabIndex) {
        const hasExplicitTab = tabIndex !== undefined && tabIndex !== null && tabIndex >= 0;
        if (panelOwner === owner) {
            if (owner === panels.battery && hasExplicitTab) {
                batteryPanel.openTab(tabIndex);
                forceActiveFocus();
            } else if (owner === panels.clock && hasExplicitTab) {
                clockPanel.selectTab(tabIndex);
                forceActiveFocus();
            } else if (owner === panels.media && hasExplicitTab) {
                mediaPanel.openTab(tabIndex);
                forceActiveFocus();
            }
            return;
        }
        const wasOpen = panelOpen;
        if (wasOpen) {
            const order = topStrip.ringOrder();
            const fromIdx = order.indexOf(panelOwner);
            const toIdx = order.indexOf(owner);
            if (fromIdx >= 0 && toIdx >= 0) {
                const n = order.length;
                const fwd = (toIdx - fromIdx + n) % n;
                panelSwitchDir = fwd <= n / 2 ? 1 : -1;
            } else {
                panelSwitchDir = 1;
            }
        } else {
            panelSwitchDir = 0;
        }
        switchingPanels = wasOpen;
        notifyPanelClosed();
        cancelInlineNotice();
        // Select the target tab before `panelOwner = owner` flips `isOpen`, so
        // lazy-loaded tabs only instantiate the requested tab (e.g. Launcher)
        // instead of briefly mounting tab 0 first.
        if (owner === panels.clock) clockPanel.selectTab(hasExplicitTab ? tabIndex : 0);
        else if (owner === panels.media) mediaPanel.openTab(hasExplicitTab ? tabIndex : 0);
        else if (owner === panels.battery) batteryPanel.openTab(hasExplicitTab ? tabIndex : 0);
        else if (owner === panels.theme) {
            themePanel.refresh();
            themePanel.openTab(hasExplicitTab ? tabIndex : 0);
        }
        lastPanelOwner = owner;
        panelOwner = owner;
        forceActiveFocus();
    }

    function closePanel() {
        switchingPanels = false;
        panelSwitchDir = 0;
        notifyPanelClosed();
        panelOwner = panels.none;
    }

    readonly property var activePanel: panelMap[panelOwner] || null
    // A sub-view, or a tab that handles Tab and the digits itself (Launcher).
    readonly property bool panelOwnsKeys: !!activePanel && (!!activePanel.inSubView || !!activePanel.capturesKeys)

    function notifyPanelClosed() {
        const p = panelMap[panelOwner];
        if (p && p.onClosed) p.onClosed();
    }

    // --- Two-phase animated inline notice ("fade others first, then slide") ---
    Timer {
        id: inlineShiftTimer
        interval: 140
        onTriggered: {
            island.inlineSlotShifted = true;
            island.inlineTextVisible = true;
        }
    }

    Timer {
        id: inlineHoldTimer
        onTriggered: {
            island.inlineTextVisible = false;
            island.inlineSlotShifted = false;
            inlineRestoreTimer.restart();
        }
    }

    Timer {
        id: inlineRestoreTimer
        interval: 230
        onTriggered: {
            island.inlineOthersHidden = false;
            island.inlineNotice = null;
        }
    }

    function cancelInlineNotice() {
        inlineShiftTimer.stop();
        inlineHoldTimer.stop();
        inlineRestoreTimer.stop();
        inlineOthersHidden = false;
        inlineSlotShifted = false;
        inlineTextVisible = false;
        inlineNotice = null;
    }

    function fireInlineNotice(slot, text, opts, ms) {
        if (panelOpen || overviewOpen || tkActive) return;
        inlineShiftTimer.stop();
        inlineHoldTimer.stop();
        inlineRestoreTimer.stop();
        const o = opts || {};
        const alreadySame = inlineActive && lastInlineNotice.slot === slot && inlineSlotShifted;
        const payload = {
            slot: slot,
            text: text || "",
            accent: !!o.accent,
            wide: !!o.wide
        };
        lastInlineNotice = payload;
        inlineNotice = payload;
        inlineOthersHidden = true;
        if (alreadySame) {
            inlineSlotShifted = true;
            inlineTextVisible = true;
            inlineHoldTimer.interval = ms;
            inlineHoldTimer.restart();
        } else {
            inlineSlotShifted = false;
            inlineTextVisible = false;
            inlineShiftTimer.restart();
            inlineHoldTimer.interval = ms + inlineShiftTimer.interval;
            inlineHoldTimer.restart();
        }
    }

    // --- Direct left-click actions for each notch widget ---
    function showDateNotice() {
        if (panelOpen) {
            openPanel(panels.clock);
            return;
        }
        fireInlineNotice(panels.clock, island.dateText || "TODAY", { accent: true }, 2400);
    }

    function toggleMediaPlayback() {
        if (panelOpen) {
            openPanel(panels.media);
            return;
        }
        if (mediaPlayer && mediaPlayer.canTogglePlaying) {
            const willPlay = mediaPlayer.playbackState !== MprisPlaybackState.Playing;
            mediaPlayer.togglePlaying();
            fireInlineNotice(
                panels.media,
                willPlay ? (mediaText || "PLAYING") : "PAUSED",
                { accent: willPlay, wide: willPlay && mediaText !== "" },
                2200
            );
        } else {
            toggleAudioMute();
        }
    }

    function cyclePowerProfile() {
        if (panelOpen) {
            openPanel(panels.battery);
            return;
        }
        const order = PowerProfiles.hasPerformanceProfile
            ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
            : [PowerProfile.PowerSaver, PowerProfile.Balanced];
        const idx = order.indexOf(PowerProfiles.profile);
        const next = order[(idx + 1) % order.length];
        PowerProfiles.profile = next;
        const label = next === PowerProfile.PowerSaver ? "POWER SAVER"
            : next === PowerProfile.Performance ? "PERFORMANCE"
            : "BALANCED";
        fireInlineNotice(panels.battery, label, { accent: next === PowerProfile.Performance }, 2200);
    }

    function togglePolarity() {
        const nextMode = notchTheme.isLight ? "dark" : "light";
        themePanel.applyPolarity(nextMode);
        if (!panelOpen) {
            fireInlineNotice(
                panels.theme,
                nextMode === "light" ? "LIGHT MODE" : "DARK MODE",
                { accent: true },
                1800
            );
        }
    }

    function toggleNightMode() {
        displayState.updateDisplayState({ nightMode: !displayState.nightMode });
        if (!panelOpen) {
            fireInlineNotice(
                panels.theme,
                !displayState.nightMode ? "NIGHT MODE OFF"
                    : displayState.nightEffectActive ? "NIGHT MODE ON"
                    : "NIGHT MODE · FROM " + displayState.scheduleStart,
                { accent: displayState.nightMode && displayState.nightEffectActive },
                2000
            );
        }
    }

    // --- Takeovers: transient, never interrupt an open panel ---
    function fireTakeover(kind, opts, ms) {
        if (panelOpen || overviewOpen) return;
        const payload = {
            kind: kind,
            icon: opts.icon || "",
            label: opts.label || "",
            app: opts.app || "",
            text: opts.text || "",
            bar: !!opts.bar,
            value: opts.value || 0
        };
        lastTakeover = payload;
        takeover = payload;
        tkTimer.interval = ms;
        tkTimer.restart();
    }

    Timer {
        id: tkTimer
        onTriggered: island.takeover = null
    }

    // --- Notifications: the notch is the only surface ---
    // Only one process may own the notification service: the UI kit gallery
    // hosts a second Island and turns this off.
    property bool notificationServer: true

    Loader {
        active: island.notificationServer
        sourceComponent: NotificationServer {
            id: notifServer

            bodySupported: true
            bodyMarkupSupported: true
            bodyHyperlinksSupported: false
            bodyImagesSupported: false
            actionsSupported: true
            actionIconsSupported: true
            imageSupported: true
            inlineReplySupported: false
            persistenceSupported: false
            keepOnReload: true

            // A running Focus can mute notifications (rule in Wellbeing › Focus).
            onNotification: n => {
                if (clockPanel.wellbeing.muting) {
                    clockPanel.wellbeing.hold((n.appName || "").toUpperCase(), n.summary || n.body || "");
                    return;
                }
                island.fireTakeover(island.takeoverKinds.notification, {
                    icon: "notifications",
                    app: (n.appName || "").toUpperCase(),
                    text: n.summary || n.body || ""
                }, 6000);
            }
        }
    }

    // --- Volume & Microphone (Pipewire default sink/source, armed against startup pops) ---
    // Shared with Battery and Media panels so Pipewire tracking lives in one place.
    readonly property var sink: RuntimeMode.preview ? null : Pipewire.defaultAudioSink
    readonly property var audioSource: RuntimeMode.preview ? null : Pipewire.defaultAudioSource
    readonly property var audioSinks: {
        if (RuntimeMode.preview) return [];
        const nodes = Pipewire.nodes.values;
        const out = [];
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            if (n && n.isSink && !n.isStream && n.audio) out.push(n);
        }
        return out;
    }
    readonly property var audioSources: {
        if (RuntimeMode.preview) return [];
        const nodes = Pipewire.nodes.values;
        const out = [];
        for (let i = 0; i < nodes.length; i++) {
            const n = nodes[i];
            if (n && !n.isSink && !n.isStream && n.audio) out.push(n);
        }
        return out;
    }
    readonly property real audioVolume: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool audioMuted: sink && sink.audio ? sink.audio.muted : false
    readonly property real micVolume: audioSource && audioSource.audio ? audioSource.audio.volume : 0
    readonly property bool micMuted: audioSource && audioSource.audio ? audioSource.audio.muted : false

    PwObjectTracker {
        objects: {
            const list = [];
            if (island.sink) list.push(island.sink);
            if (island.audioSource) list.push(island.audioSource);
            for (let i = 0; i < island.audioSinks.length; i++) {
                list.push(island.audioSinks[i]);
            }
            for (let i = 0; i < island.audioSources.length; i++) {
                list.push(island.audioSources[i]);
            }
            return list;
        }
    }

    function setAudioVolume(v) {
        if (sink && sink.audio) {
            sink.audio.muted = false;
            sink.audio.volume = Math.min(1, Math.max(0, v));
        }
    }

    function toggleAudioMute() {
        if (sink && sink.audio) {
            sink.audio.muted = !sink.audio.muted;
        }
    }

    function setMicVolume(v) {
        if (audioSource && audioSource.audio) {
            audioSource.audio.muted = false;
            audioSource.audio.volume = Math.min(1, Math.max(0, v));
        }
    }

    function toggleMicMute() {
        if (audioSource && audioSource.audio) {
            audioSource.audio.muted = !audioSource.audio.muted;
        }
    }

    function setDefaultAudioSink(node) {
        if (node) Pipewire.preferredDefaultAudioSink = node;
    }

    function setDefaultAudioSource(node) {
        if (node) Pipewire.preferredDefaultAudioSource = node;
    }

    property bool audioArmed: false
    property real prevVolume: 0
    property bool prevMuted: false

    Connections {
        target: Pipewire
        function onDefaultAudioSinkChanged() {
            island.audioArmed = false;
        }
    }

    Connections {
        target: island.sink ? island.sink.audio : null
        function onVolumesChanged() { island.onAudioChanged() }
        function onMutedChanged() { island.onAudioChanged() }
    }

    function onAudioChanged() {
        const audio = sink.audio;
        if (!audioArmed) {
            prevVolume = audio.volume;
            prevMuted = audio.muted;
            audioArmed = true;
            return;
        }
        const volumeChanged = Math.abs(audio.volume - prevVolume) > 0.001;
        const muteChanged = audio.muted !== prevMuted;
        prevVolume = audio.volume;
        prevMuted = audio.muted;
        if (volumeChanged || muteChanged) {
            fireTakeover(takeoverKinds.volume, {
                icon: audio.muted ? "volume_off" : "volume_up",
                label: "VOLUME",
                bar: true,
                value: audio.volume
            }, 2000);
        }
    }

    // --- Brightness (runtime osd.json written by lomo-ctl brightness) ---
    readonly property string osdPath: Quickshell.env("LOMO_OSD_FILE")
        || (((Quickshell.env("XDG_RUNTIME_DIR") || "") + "/lomo/osd.json"))

    // Armed only on an actual runtime file change, never on the initial load
    // of a stale osd.json left over from before a Quickshell reload.
    property bool osdArmed: false

    FileView {
        id: osdFile
        path: island.osdPath
        watchChanges: true
        onFileChanged: {
            island.osdArmed = true;
            reload();
        }
        adapter: JsonAdapter {
            id: osdEvent
            property string kind: ""
            property real value: 0
            onKindChanged: island.onBrightnessEvent()
            onValueChanged: island.onBrightnessEvent()
        }
    }

    function onBrightnessEvent() {
        if (!osdArmed || osdEvent.kind !== takeoverKinds.brightness) return;
        fireTakeover(takeoverKinds.brightness, {
            icon: "brightness_6",
            label: "BRIGHTNESS",
            bar: true,
            value: osdEvent.value
        }, 2000);
    }

    // --- Power transitions (UPower charging/discharging, armed against startup) ---
    property bool powerArmed: false
    property bool prevCharging: false

    function syncPowerState() {
        if (!hasBattery) return;
        if (!powerArmed) {
            prevCharging = charging;
            powerArmed = true;
            return;
        }
        if (charging === prevCharging) return;
        prevCharging = charging;
        fireInlineNotice(
            panels.battery,
            charging ? "CHARGING" : "DISCHARGING",
            { accent: charging },
            2500
        );
    }

    onHasBatteryChanged: syncPowerState()
    onChargingChanged: syncPowerState()
    Component.onCompleted: syncPowerState()

    // --- Focused-window notice (~1.5s, debounced, notch-styled app badge +
    // app name & cleaned title) ---
    property string focusedKey: ""
    property var pendingFocusWindow: null

    Timer {
        id: focusDebounceTimer
        interval: 90
        onTriggered: {
            const w = island.pendingFocusWindow;
            if (!w) return;
            // Don't clobber higher-priority takeovers (notifications, volume, etc.).
            if (island.tkActive && island.takeover.kind !== island.takeoverKinds.title) return;
            const meta = appMeta.resolve(w.appId, w.title);
            if (!meta.appName && !meta.title) return;
            island.fireTakeover(island.takeoverKinds.title, {
                icon: meta.glyph,
                app: meta.appName,
                text: meta.title
            }, 1500);
        }
    }

    onFocusedWindowChanged: {
        const w = focusedWindow;
        if (!w) {
            focusedKey = "";
            pendingFocusWindow = null;
            focusDebounceTimer.stop();
            return;
        }
        const key = String(w.id);
        if (focusedKey !== "" && key !== focusedKey) {
            pendingFocusWindow = w;
            focusDebounceTimer.restart();
        }
        focusedKey = key;
    }

    // --- Media track change / media start (~3s inline animated notice) ---
    property string prevTrackKey: ""
    property bool mediaArmed: false
    onMediaTextChanged: {
        if (mediaText === prevTrackKey) return;
        const was = prevTrackKey;
        prevTrackKey = mediaText;
        if (was === "" && !mediaArmed) {
            mediaArmed = true;
            return;
        }
        if (mediaText !== "") {
            fireInlineNotice(panels.media, mediaText, { wide: true }, 3000);
        }
    }

    function togglePanel(owner) {
        if (panelOwner === owner) closePanel();
        else openPanel(owner);
    }

    // Seamless 1px bridge into the top screen frame (prevents fractional-DPI seams).
    Rectangle {
        x: island.animEarRadius
        y: -1
        width: Math.max(0, island.width - 2 * island.animEarRadius)
        height: 2
        color: island.surfaceColor
        visible: island.frameThickness > 0
    }

    // --- Silhouette: pure black/white notch with concave top ears ---
    // Rendered with a GPU Rectangle for the body plus two static 16x16 concave
    // ear Shapes scaled via GPU transform, eliminating per-frame CurveRenderer
    // CPU re-tessellation while animating width/height/radii.
    component EarFillet: Shape {
        id: ear
        property real scaleFactor: island.animEarRadius / 16
        property bool mirrored: false
        width: 16
        height: 16
        antialiasing: true
        preferredRendererType: Shape.CurveRenderer
        transform: Scale {
            xScale: ear.mirrored ? -ear.scaleFactor : ear.scaleFactor
            yScale: ear.scaleFactor
        }

        ShapePath {
            strokeWidth: 0
            strokeColor: "transparent"
            fillColor: island.surfaceColor

            startX: 0
            startY: 0
            PathArc {
                x: 16
                y: 16
                radiusX: 16
                radiusY: 16
                direction: PathArc.Clockwise
            }
            PathLine { x: 17.5; y: 16 }
            PathLine { x: 17.5; y: -1 }
            PathLine { x: 0; y: -1 }
            PathLine { x: 0; y: 0 }
        }

        ShapePath {
            strokeWidth: 1
            strokeColor: island.strokeColor
            fillColor: "transparent"

            startX: 0
            startY: 0
            PathArc {
                x: 16
                y: 16
                radiusX: 16
                radiusY: 16
                direction: PathArc.Clockwise
            }
        }
    }

    Item {
        id: notchShape
        anchors.fill: parent

        // Rounded bottom body (top corners pushed above y=0 and clipped away)
        Item {
            x: island.animEarRadius
            y: 0
            width: Math.max(0, island.width - 2 * island.animEarRadius)
            height: island.height
            clip: true

            Rectangle {
                x: 0
                y: -island.animBottomRadius
                width: parent.width
                height: parent.height + island.animBottomRadius
                radius: island.animBottomRadius
                color: island.surfaceColor
                border.width: 1
                border.color: island.strokeColor
            }
        }

        // Left & right static concave ear fillets (overlap body edge by 1.5px
        // in the ear zone to seamlessly mask the vertical body stroke there)
        EarFillet {
            x: 0
            y: 0
            mirrored: false
        }

        EarFillet {
            x: island.width
            y: 0
            mirrored: true
        }
    }

    // Notch-level keyboard shortcuts (Escape / Tab / Shift+Tab / 1-4 arrive
    // through exclusive panel focus when a menu is open).
    function cycleWidgetRight() {
        if (!panelOpen) return;
        const order = topStrip.ringOrder();
        const idx = order.indexOf(panelOwner);
        if (idx < 0 || order.length < 2) return;
        openPanel(order[(idx + 1) % order.length]);
    }

    Keys.onEscapePressed: event => {
        // A held Esc must not walk back through a sub-view and then close the panel.
        if (event.isAutoRepeat) return;
        if (activePanel && activePanel.handleEscape && activePanel.handleEscape()) return;
        closePanel();
    }
    Keys.onTabPressed: event => {
        if (!panelOpen) return;
        if (panelOwnsKeys) {
            if (activePanel.handleKeyPressed) activePanel.handleKeyPressed(event);
            event.accepted = true;
            return;
        }
        if (event.modifiers & Qt.ShiftModifier) {
            cycleWidgetRight();
        } else if (activePanel && activePanel.cycleTab) {
            activePanel.cycleTab(1);
        }
        event.accepted = true;
    }
    Keys.onBacktabPressed: event => {
        if (!panelOpen) return;
        if (panelOwnsKeys) {
            if (activePanel.handleKeyPressed) activePanel.handleKeyPressed(event);
            event.accepted = true;
            return;
        }
        cycleWidgetRight();
        event.accepted = true;
    }
    Keys.onDigit1Pressed: event => {
        if (panelOwnsKeys) {
            if (activePanel.handleKeyPressed) activePanel.handleKeyPressed(event);
            event.accepted = true;
            return;
        }
        if (activePanel) activePanel.selectTab(0);
    }
    Keys.onDigit2Pressed: event => {
        if (panelOwnsKeys) {
            if (activePanel.handleKeyPressed) activePanel.handleKeyPressed(event);
            event.accepted = true;
            return;
        }
        if (activePanel) activePanel.selectTab(1);
    }
    Keys.onDigit3Pressed: event => {
        if (panelOwnsKeys) {
            if (activePanel.handleKeyPressed) activePanel.handleKeyPressed(event);
            event.accepted = true;
            return;
        }
        if (activePanel) activePanel.selectTab(2);
    }
    Keys.onDigit4Pressed: event => {
        if (panelOwnsKeys) {
            if (activePanel.handleKeyPressed) activePanel.handleKeyPressed(event);
            event.accepted = true;
            return;
        }
        if (activePanel) activePanel.selectTab(3);
    }
    Keys.onPressed: event => {
        if (panelOpen && activePanel && activePanel.handleKeyPressed && activePanel.handleKeyPressed(event)) {
            event.accepted = true;
        }
    }
    Keys.onReleased: event => {
        if (panelOpen && activePanel && activePanel.handleKeyReleased && activePanel.handleKeyReleased(event)) {
            event.accepted = true;
        }
    }

    // --- Inner clipped body (between the concave ears) ---
    Item {
        id: notchBody
        x: island.animEarRadius
        y: 0
        width: Math.max(0, island.width - 2 * island.animEarRadius)
        height: island.height
        clip: true

        // Subtle top inner sheen when a panel is expanded (adds depth on AMOLED)
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 28
            anchors.rightMargin: 28
            height: 1
            opacity: island.panelProgress * (notchTheme.isLight ? 0.25 : 0.35)
            visible: opacity > 0.01
            color: notchTheme.accent
        }

        // --- Unified Notch Top Strip: ordered 4-slot row (Clock, Media,
        // Theme, Battery). When a panel is open, the active slot glides to the
        // center as a labeled hero capsule while the other slots move to the
        // left/right edges as dimmed quick-switchers. ---
        Item {
            id: topStrip
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 6 + 10 * island.panelProgress
            anchors.rightMargin: 6 + 10 * island.panelProgress
            anchors.top: parent.top
            anchors.topMargin: 4 + 4 * island.panelProgress
            height: 22 + 4 * island.panelProgress
            opacity: island.tkActive && !island.panelOpen ? 0 : 1
            scale: island.tkActive && !island.panelOpen ? 0.96 : 1.0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
            }
            Behavior on scale {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }

            readonly property real slotGap: 2
            readonly property real totalStripWidth: clockEntry.idleWidth
                + slotGap + mediaSlot.idleWidth
                + slotGap + themeSlot.idleWidth
                + (island.hasBattery ? (slotGap + batterySlot.idleWidth) : 0)
            readonly property real stripOffset: Math.max(0, Math.round((width - totalStripWidth) / 2))
            readonly property real clockNormalX: stripOffset
            readonly property real mediaNormalX: clockNormalX + clockEntry.idleWidth + slotGap
            readonly property real themeNormalX: mediaNormalX + mediaSlot.idleWidth + slotGap
            readonly property real battNormalX: themeNormalX + themeSlot.idleWidth + slotGap

            // Circular-ring normalized position (-1 = left, 0 = center, +1 = right).
            // Uses `effectivePanelOwner` so closing keeps ring positions frozen while
            // `panelProgress` glides every slot directly back to `normalX` in lockstep
            // with the notch width spring.
            function ringOrder() {
                return island.hasBattery
                    ? [island.panels.clock, island.panels.media, island.panels.theme, island.panels.battery]
                    : [island.panels.clock, island.panels.media, island.panels.theme];
            }

            function ringRelativeIndex(name, owner) {
                const order = ringOrder();
                const activeIdx = order.indexOf(owner);
                const myIdx = order.indexOf(name);
                if (activeIdx < 0 || myIdx < 0) return -1;
                return (myIdx - activeIdx + order.length) % order.length;
            }

            function ringPosFor(name) {
                const n = ringOrder().length;
                const rel = ringRelativeIndex(name, island.effectivePanelOwner);
                if (rel < 0 || rel === 0 || (n === 4 && rel === 2)) return 0;
                if (rel === n - 1) return -1;
                return 1;
            }

            function slotOpposite(name) {
                if (!island.panelOpen || !island.hasBattery) return false;
                return ringRelativeIndex(name, island.panelOwner) === 2;
            }

            readonly property real clockRingPos: ringPosFor(island.panels.clock)
            readonly property real mediaRingPos: ringPosFor(island.panels.media)
            readonly property real themeRingPos: ringPosFor(island.panels.theme)
            readonly property real battRingPos: ringPosFor(island.panels.battery)

            readonly property real shiftedSlotWidth: {
                const s = island.lastInlineNotice.slot;
                if (s === island.panels.clock) return clockEntry.idleWidth;
                if (s === island.panels.media) return mediaSlot.idleWidth;
                if (s === island.panels.battery) return batterySlot.idleWidth;
                if (s === island.panels.theme) return themeSlot.idleWidth;
                return 0;
            }

            function slotHidden(name) {
                return island.inlineOthersHidden && island.lastInlineNotice.slot !== name;
            }

            function slotShifted(name) {
                return island.inlineSlotShifted && island.lastInlineNotice.slot === name;
            }

            // Shared top-strip slot container: phase-locks open/close motion to
            // `island.panelProgress` (zero lag against the notch width spring),
            // and smoothly slides along the circular ring when switching panels.
            component StripSlot: Item {
                id: slotRoot
                required property string slotName
                required property real normalX
                required property real targetRingPos
                property bool slotAvailable: true
                property bool hovered: false
                readonly property bool active: island.panelOwner === slotName
                readonly property bool isSatellite: island.panelOpen && !active
                readonly property bool hidden: topStrip.slotHidden(slotName)
                readonly property bool opposite: topStrip.slotOpposite(slotName)
                readonly property bool shifted: topStrip.slotShifted(slotName)

                property real shiftProgress: shifted ? 1.0 : 0.0
                Behavior on shiftProgress {
                    NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
                }

                // Animate ring position whenever switching between two open panels;
                // during idle <-> open, `panelProgress` alone drives the smooth ease.
                property real animRingPos: targetRingPos
                Behavior on animRingPos {
                    enabled: island.switchingPanels
                    NotchEase {}
                }

                readonly property real ringX: (1 + animRingPos) * Math.max(0, topStrip.width - width) / 2
                readonly property real panelX: normalX + (ringX - normalX) * island.panelProgress
                z: active ? 2 : opposite ? 0 : 1
                x: panelX + (Math.max(0, topStrip.width - width) - panelX) * shiftProgress
                anchors.verticalCenter: parent.verticalCenter
                height: active ? 26 : 22
                clip: true
                opacity: (hidden || opposite) ? 0 : isSatellite ? (hovered ? 1.0 : 0.55) : 1.0
                scale: (hidden || opposite) ? 0.88 : 1.0
                visible: slotAvailable && opacity > 0.01
                enabled: slotAvailable && !hidden && !opposite

                Behavior on width {
                    NotchEase {}
                }
                Behavior on height {
                    NotchEase {}
                }
                Behavior on opacity {
                    NumberAnimation { duration: 200; easing.type: Easing.OutQuad }
                }
                Behavior on scale {
                    NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: slotRoot.active ? 14 : 8
                    color: slotRoot.active
                        ? notchTheme.surfacePill
                        : slotRoot.hovered
                            ? island.withAlpha(notchTheme.fg, 0.09)
                            : notchTheme.softClear
                    border.width: slotRoot.active ? 1 : 0
                    border.color: notchTheme.cardBorderAccent
                    Behavior on color {
                        ColorAnimation { duration: 160 }
                    }
                }
            }

            // Inline notice text: fades in on the left after the other slots
            // disappear and the owning widget slides to the right edge.
            Item {
                id: inlineNoticeBox
                x: 4
                y: 0
                width: Math.max(0, parent.width - topStrip.shiftedSlotWidth - 12)
                height: parent.height
                clip: true
                opacity: island.inlineTextVisible && !island.panelOpen && !island.tkActive ? 1 : 0
                scale: opacity > 0.5 ? 1.0 : 0.96
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation { duration: 160; easing.type: Easing.OutQuad }
                }
                Behavior on scale {
                    NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignLeft
                    text: island.lastInlineNotice.text
                    color: island.lastInlineNotice.accent
                        ? notchTheme.accent : notchTheme.fg
                    font.family: island.uiFontFamily
                    font.pixelSize: island.lastInlineNotice.wide ? 12 : 11
                    font.weight: island.lastInlineNotice.wide ? Font.Medium : Font.DemiBold
                    font.letterSpacing: island.lastInlineNotice.wide ? 0.2 : 1.3
                    elide: Text.ElideRight
                }
            }

            // 1. Clock slot (compact HH:mm:ss idle, HH:mm as side satellite,
            // prominent HH:mm:ss capsule when active): left-click opens Clock
            // panel; right-click shows inline date notice.
            StripSlot {
                id: clockEntry
                slotName: island.panels.clock
                normalX: topStrip.clockNormalX
                targetRingPos: topStrip.clockRingPos
                hovered: clockMouse.containsMouse
                readonly property real idleWidth: Math.ceil(clockMetrics.tightBoundingRect.width) + 4
                readonly property real compactWidth: Math.ceil(clockCompactMetrics.tightBoundingRect.width) + 6
                readonly property real heroWidth: Math.ceil(clockHeroMetrics.tightBoundingRect.width) + 22
                width: active ? heroWidth : isSatellite ? compactWidth : idleWidth

                TextMetrics {
                    id: clockMetrics
                    font.family: island.uiFontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.6
                    font.features: ({ "tnum": 1 })
                    text: "00:00"
                }

                TextMetrics {
                    id: clockCompactMetrics
                    font.family: island.uiFontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.4
                    font.features: ({ "tnum": 1 })
                    text: "00:00"
                }

                TextMetrics {
                    id: clockHeroMetrics
                    font.family: island.uiFontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                    font.features: ({ "tnum": 1 })
                    text: "00:00:00"
                }

                Text {
                    id: clockLabel
                    anchors.centerIn: parent
                    text: clockEntry.active
                        ? (island.clockSecondsText || island.clockText)
                        : island.clockText
                    color: clockEntry.active ? notchTheme.accent : notchTheme.fg
                    font.family: island.uiFontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.6
                    font.features: ({ "tnum": 1 })
                    scale: clockEntry.active ? 1.06 : clockEntry.isSatellite ? 0.92 : 1.0
                    Behavior on scale {
                        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                    }
                    Behavior on color {
                        ColorAnimation { duration: 140 }
                    }
                }

                MouseArea {
                    id: clockMouse
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) island.showDateNotice();
                        else island.togglePanel(island.panels.clock);
                    }
                }
            }

            // 2. Media slot: left-click opens Media panel; right-click toggles
            // play/pause (or mute).
            StripSlot {
                id: mediaSlot
                slotName: island.panels.media
                normalX: topStrip.mediaNormalX
                targetRingPos: topStrip.mediaRingPos
                hovered: slotMouse.containsMouse
                readonly property bool present: island.mediaPlayer !== null
                readonly property bool playing: island.mediaPlayer
                    ? island.mediaPlayer.playbackState === MprisPlaybackState.Playing
                    : false
                readonly property string artUrl: island.mediaPlayer && island.mediaPlayer.trackArtUrl
                    ? String(island.mediaPlayer.trackArtUrl) : ""
                readonly property bool hasArt: present && miniArtBox.ready
                readonly property real idleWidth: mediaIconRow.implicitWidth + 10
                width: active ? (mediaContentRow.implicitWidth + 20) : idleWidth

                Row {
                    id: mediaContentRow
                    anchors.centerIn: parent
                    spacing: 7

                    Row {
                        id: mediaIconRow
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6

                        NotchMediaArt {
                            id: miniArtBox
                            visible: mediaSlot.hasArt
                            anchors.verticalCenter: parent.verticalCenter
                            width: 16
                            height: 16
                            radius: 4
                            source: mediaSlot.artUrl
                        }

                        NotchWaveform {
                            anchors.verticalCenter: parent.verticalCenter
                            theme: notchTheme
                            compact: true
                            present: mediaSlot.present
                            playing: mediaSlot.playing && !island.overviewOpen && topStrip.visible
                            highlighted: slotMouse.containsMouse || mediaSlot.active
                        }
                    }

                    Text {
                        visible: opacity > 0.01
                        opacity: mediaSlot.active ? 1 : 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "MEDIA"
                        color: notchTheme.accent
                        font.family: island.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.1
                        Behavior on opacity {
                            NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
                        }
                    }
                }

                MouseArea {
                    id: slotMouse
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) island.toggleMediaPlayback();
                        else island.togglePanel(island.panels.media);
                    }
                }
            }

            // 3. Battery slot: left-click opens Battery / Control Center panel;
            // right-click cycles power profile.
            StripSlot {
                id: batterySlot
                slotName: island.panels.battery
                normalX: topStrip.battNormalX
                targetRingPos: topStrip.battRingPos
                slotAvailable: island.hasBattery
                hovered: battMouse.containsMouse
                readonly property bool low: !island.charging && island.batteryPercent <= 20
                readonly property real level: Math.min(1, Math.max(0, island.batteryPercent / 100))
                readonly property bool wifiConnected: batteryPanel.activeWifiNetwork !== null
                readonly property real wifiStrength: wifiConnected ? Number(batteryPanel.activeWifiNetwork.signalStrength || 0) : 0
                readonly property int wifiBars: !wifiConnected ? 0 : (wifiStrength >= 0.66 ? 3 : (wifiStrength >= 0.33 ? 2 : 1))
                readonly property color statusColor: low ? notchTheme.danger
                    : (island.charging || active) ? notchTheme.accent
                    : notchTheme.fg
                readonly property real idleWidth: Math.ceil(battCluster.implicitWidth) + 6
                width: active ? (Math.ceil(battCluster.implicitWidth) + 20) : idleWidth

                // Ultra-minimal status cluster: Wi-Fi icon + battery percentage (twin of clock).
                Row {
                    id: battCluster
                    anchors.centerIn: parent
                    spacing: 6

                    UiIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        theme: notchTheme
                        name: "wifi"
                        size: 16
                        color: !batterySlot.wifiConnected
                            ? island.withAlpha(notchTheme.fg, 0.25)
                            : (batterySlot.active ? notchTheme.accent : island.withAlpha(notchTheme.fg, 0.88))
                        font.variableAxes: ({
                            "wght": 550,
                            "opsz": 20,
                            "GRAD": notchTheme.isLight ? 0 : -25,
                            "FILL": 0
                        })
                    }

                    Text {
                        id: battPctText
                        anchors.verticalCenter: parent.verticalCenter
                        text: island.batteryPercent + "%"
                        color: batterySlot.statusColor
                        font.family: island.uiFontFamily
                        font.pixelSize: 12
                        font.weight: (island.charging || batterySlot.low || batterySlot.active) ? Font.DemiBold : Font.Medium
                        font.features: ({ "tnum": 1 })

                        SequentialAnimation on opacity {
                            running: batterySlot.low && !island.overviewOpen && topStrip.visible
                            loops: Animation.Infinite
                            onRunningChanged: if (!running) battPctText.opacity = 1
                            NumberAnimation { to: 0.4; duration: 900; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 1.0; duration: 900; easing.type: Easing.InOutSine }
                        }
                    }
                }

                MouseArea {
                    id: battMouse
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) island.cyclePowerProfile();
                        else island.togglePanel(island.panels.battery);
                    }
                }
            }

            // 4. Theme slot (sun/moon): left-click opens Theme & Night Mode
            // panel; right-click toggles Dark ↔ Light.
            StripSlot {
                id: themeSlot
                slotName: island.panels.theme
                normalX: topStrip.themeNormalX
                targetRingPos: topStrip.themeRingPos
                hovered: themeMouse.containsMouse
                readonly property real idleWidth: 22
                width: active ? (themeHeroRow.implicitWidth + 20) : idleWidth

                Row {
                    id: themeHeroRow
                    anchors.centerIn: parent
                    spacing: 6

                    NotchGlyph {
                        anchors.verticalCenter: parent.verticalCenter
                        name: notchTheme.isLight ? "sun" : "moon"
                        color: displayState.nightMode && displayState.nightEffectActive
                            ? notchTheme.warning
                            : themeSlot.active ? notchTheme.accent : notchTheme.fg
                        size: 14
                    }

                    Text {
                        visible: opacity > 0.01
                        opacity: themeSlot.active ? 1 : 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: "THEME"
                        color: displayState.nightMode && displayState.nightEffectActive ? notchTheme.warning : notchTheme.accent
                        font.family: island.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.1
                        Behavior on opacity {
                            NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
                        }
                    }
                }

                MouseArea {
                    id: themeMouse
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) island.togglePolarity();
                        else island.togglePanel(island.panels.theme);
                    }
                }
            }
        }

        // --- Focused-window notice: anchored to the exact topStrip geometry so
        // the themed app badge stays pinned to the left slot (like Media),
        // followed by a hairline divider and centered App Name · Clean Title
        // (matching CHARGING / DISCHARGING), while workspaces stay visible. ---
        Item {
            id: focusNoticeBar
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            anchors.top: parent.top
            anchors.topMargin: 4
            height: 22
            opacity: island.tkIsTitle && !island.panelOpen ? 1 : 0
            scale: island.tkIsTitle && !island.panelOpen ? 1.0 : 0.96
            visible: opacity > 0.01

            readonly property var payload: island.lastTakeover

            Behavior on opacity {
                NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
            }
            Behavior on scale {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }

            // Fixed left app icon aligned flush with workspaceStrip's left edge.
            Item {
                id: focusAppBadge
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: 16
                height: 22

                Text {
                    anchors.centerIn: parent
                    text: focusNoticeBar.payload.icon || "web_asset"
                    color: notchTheme.accent
                    font.family: island.iconFontFamily
                    font.pixelSize: 15
                    font.weight: Font.Medium
                }
            }

            // App name + cleaned window title attached directly to the icon,
            // bounded flush with workspaceStrip's right edge.
            Item {
                id: focusTextArea
                anchors.left: focusAppBadge.right
                anchors.leftMargin: 6
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                clip: true

                Row {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Text {
                        id: focusAppText
                        visible: focusNoticeBar.payload.app !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: focusNoticeBar.payload.app
                        color: notchTheme.accent
                        font.family: island.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.0
                    }

                    Text {
                        id: focusSep
                        visible: focusNoticeBar.payload.app !== "" && focusNoticeBar.payload.text !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        text: "·"
                        color: notchTheme.fgMuted
                        opacity: 0.6
                        font.family: island.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: Font.Bold
                    }

                    Text {
                        id: focusTitleText
                        visible: focusNoticeBar.payload.text !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.min(
                            implicitWidth,
                            Math.max(0, focusTextArea.width
                                - (focusNoticeBar.payload.app !== ""
                                    ? focusAppText.implicitWidth + focusSep.implicitWidth + 12
                                    : 0)))
                        text: focusNoticeBar.payload.text
                        color: notchTheme.fg
                        font.family: island.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                }
            }
        }

        // --- Full takeover block: replaces idle row + workspaces on transient
        // events (notifications, volume, brightness, media track) ---
        Row {
            id: tkRow
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -1
            spacing: 10
            opacity: island.tkActive && !island.tkIsTitle && !island.panelOpen ? 1 : 0
            scale: island.tkActive && !island.tkIsTitle && !island.panelOpen ? 1.0 : 0.96
            visible: opacity > 0.01

            readonly property var payload: island.lastTakeover

            Behavior on opacity {
                NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
            }
            Behavior on scale {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }

            Text {
                visible: tkRow.payload.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: tkRow.payload.icon
                color: notchTheme.accent
                font.family: island.iconFontFamily
                font.pixelSize: 18
            }

            Text {
                id: tkAppLabel
                visible: tkRow.payload.app !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: tkRow.payload.app
                color: notchTheme.accent
                font.family: island.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }

            Text {
                id: tkLabelItem
                visible: tkRow.payload.label !== ""
                anchors.verticalCenter: parent.verticalCenter
                text: tkRow.payload.label
                color: notchTheme.fgMuted
                font.family: island.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
                font.weight: Font.DemiBold
                font.letterSpacing: 1
            }

            Text {
                id: tkTextItem
                visible: tkRow.payload.text !== ""
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(
                    implicitWidth,
                    Math.max(0, Math.min(340,
                        notchBody.width - 32
                        - (tkRow.payload.icon !== "" ? 28 : 0)
                        - (tkRow.payload.app !== "" ? tkAppLabel.implicitWidth + 10 : 0)
                        - (tkRow.payload.label !== "" ? tkLabelItem.implicitWidth + 10 : 0))))
                text: tkRow.payload.text
                color: notchTheme.fg
                font.family: island.uiFontFamily
                font.pixelSize: 12
                elide: Text.ElideRight
            }

            // Volume / brightness bar: 100px, gradient accent fill.
            Item {
                visible: tkRow.payload.bar
                anchors.verticalCenter: parent.verticalCenter
                width: 100
                height: 4
                clip: true

                Rectangle {
                    anchors.fill: parent
                    radius: 2
                    color: island.withAlpha(notchTheme.fg, 0.16)
                }

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * Math.min(1, Math.max(0, tkRow.payload.value))
                    radius: 2
                    color: notchTheme.accent
                }
            }
        }

        // --- Minimal full-width gradient workspace bars (always visible at the
        // bottom of both the idle notch, expanded panels, and focus takeovers;
        // hidden only on full takeovers like volume, brightness, notifications).
        // Wrapped in a plain Item so `width` strictly follows `notchBody.width`
        // without QQuickRow implicitWidth feedback during width animations. ---
        Item {
            id: workspaceStrip
            z: 2
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: island.panelOpen ? 22
                : island.tkIsTitle ? 16 : 8
            anchors.rightMargin: island.panelOpen ? 22
                : island.tkIsTitle ? 16 : 9
            anchors.bottom: parent.bottom
            anchors.bottomMargin: island.panelOpen ? 6 : 4
            height: 9
            readonly property real barSpacing: 5
            readonly property bool hiddenByTakeover: island.tkActive
                && !island.tkIsTitle && !island.panelOpen
            opacity: hiddenByTakeover ? 0 : 1
            visible: opacity > 0.01
            enabled: !hiddenByTakeover

            Behavior on anchors.leftMargin { NotchEase {} }
            Behavior on anchors.rightMargin { NotchEase {} }
            Behavior on anchors.bottomMargin { NotchEase {} }

            readonly property int wsCount: Math.max(1, island.visibleWorkspaces.length)
            readonly property bool anyFocused: {
                for (let i = 0; i < island.visibleWorkspaces.length; i++) {
                    if (island.visibleWorkspaces[i].focused === true) return true;
                }
                return false;
            }
            readonly property real focusedWeight: 1.8
            property real animFocusedBonus: anyFocused ? (focusedWeight - 1.0) : 0.0
            Behavior on animFocusedBonus {
                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
            }
            readonly property real totalWeight: wsCount + animFocusedBonus
            readonly property real availWidth: Math.max(
                0, width - (wsCount - 1) * barSpacing)

            Behavior on opacity {
                NumberAnimation { duration: 160; easing.type: Easing.OutQuad }
            }

            Row {
                anchors.fill: parent
                spacing: workspaceStrip.barSpacing

                Repeater {
                    model: island.visibleWorkspaces
                    delegate: Item {
                        id: wsBar
                        required property var modelData
                        required property int index
                        readonly property bool focused: modelData.focused === true
                        readonly property bool occupied: modelData.occupied === true
                        readonly property int total: workspaceStrip.wsCount
                        readonly property real tStart: total > 1 ? index / total : 0.0
                        readonly property color gradStart: notchTheme.mixColors(
                            notchTheme.accent, notchTheme.secondary, tStart)
                        // Animate only the focus weight, never the pixel width, so
                        // bars track the notch's animated width with zero lag or overflow.
                        property real animWeight: focused ? workspaceStrip.focusedWeight : 1.0
                        Behavior on animWeight {
                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                        }
                        readonly property real barWidth: workspaceStrip.availWidth * animWeight / workspaceStrip.totalWeight

                        width: barWidth
                        height: 9

                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 3
                            radius: 1.5
                            opacity: wsBar.focused ? 1.0
                                : wsMouse.containsMouse ? 0.65
                                : wsBar.occupied ? 0.42 : 0.16

                            color: wsBar.focused || wsBar.occupied || wsMouse.containsMouse
                                ? wsBar.gradStart
                                : notchTheme.fg

                            Behavior on opacity {
                                NumberAnimation { duration: 180; easing.type: Easing.OutQuad }
                            }
                        }

                        MouseArea {
                            id: wsMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: island.focusWorkspace(wsBar.modelData.id)
                        }
                    }
                }
            }
        }

        // --- Per-widget panels (fixed natural size inside clipped notchBody so
        // spring resizing never triggers per-frame relayout or text squashing;
        // choreographed with subtle scale + directional slide + staggered fade) ---
        component PanelSlot: Item {
            id: pSlot
            required property string owner
            required property real targetWidth
            required property real targetHeight
            readonly property bool active: island.panelOwner === owner
            property real slideX: 0
            property real slideY: -8

            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 44
            width: Math.max(0, targetWidth)
            height: Math.max(0, targetHeight)
            visible: opacity > 0.01
            enabled: active
            opacity: 0
            scale: 0.965
            transform: Translate {
                x: pSlot.slideX
                y: pSlot.slideY
            }

            onActiveChanged: {
                enterAnim.stop();
                exitAnim.stop();
                if (active) {
                    const dir = island.panelSwitchDir;
                    if (island.switchingPanels && dir !== 0) {
                        slideX = dir * 16;
                        slideY = 0;
                        enterOpacityPause.duration = 25;
                    } else {
                        slideX = 0;
                        slideY = -8;
                        enterOpacityPause.duration = 45;
                    }
                    enterAnim.restart();
                } else {
                    const dir = island.panelSwitchDir;
                    exitSlideX.to = (island.panelOpen && dir !== 0) ? -dir * 16 : 0;
                    exitSlideY.to = island.panelOpen ? 0 : -6;
                    exitAnim.restart();
                }
            }

            ParallelAnimation {
                id: enterAnim
                SequentialAnimation {
                    PauseAnimation { id: enterOpacityPause; duration: 45 }
                    NumberAnimation {
                        target: pSlot
                        property: "opacity"
                        to: 1.0
                        duration: 190
                        easing.type: Easing.OutQuad
                    }
                }
                NumberAnimation {
                    target: pSlot
                    property: "scale"
                    to: 1.0
                    duration: 260
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: pSlot
                    property: "slideX"
                    to: 0
                    duration: 260
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: pSlot
                    property: "slideY"
                    to: 0
                    duration: 260
                    easing.type: Easing.OutCubic
                }
            }

            ParallelAnimation {
                id: exitAnim
                NumberAnimation {
                    target: pSlot
                    property: "opacity"
                    to: 0.0
                    duration: 115
                    easing.type: Easing.OutQuad
                }
                NumberAnimation {
                    target: pSlot
                    property: "scale"
                    to: 0.965
                    duration: 140
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    id: exitSlideX
                    target: pSlot
                    property: "slideX"
                    to: 0
                    duration: 140
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    id: exitSlideY
                    target: pSlot
                    property: "slideY"
                    to: -6
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
        }

        PanelSlot {
            owner: island.panels.clock
            targetWidth: island.panelBodyWidthFor(owner) - 44
            targetHeight: island.panelHeightFor(owner) - 66

            IslandClockPanel {
                id: clockPanel
                anchors.fill: parent
                theme: notchTheme
                isOpen: island.panelOwner === island.panels.clock
                sendCommand: island.sendCommand
                windows: island.windows
                workspaces: island.workspaces
                onCloseRequested: island.closePanel()
                onFocusRestoreRequested: island.forceActiveFocus()
                onNotifyRequested: (icon, app, text) => island.fireTakeover(island.takeoverKinds.notification, { icon: icon, app: app, text: text }, 5000)
            }
        }

        PanelSlot {
            owner: island.panels.battery
            targetWidth: batteryPanel.preferredWidth - 44
            targetHeight: batteryPanel.preferredHeight - 66

            IslandBatteryPanel {
                id: batteryPanel
                anchors.fill: parent
                isOpen: island.panelOwner === island.panels.battery
                theme: notchTheme
                hasBattery: island.hasBattery
                batteryPercent: island.batteryPercent
                charging: island.charging
                battery: island.battery
                audioSink: island.sink
                audioSinks: island.audioSinks
                audioSource: island.audioSource
                audioSources: island.audioSources
                audioVolume: island.audioVolume
                audioMuted: island.audioMuted
                setAudioVolume: island.setAudioVolume
                toggleAudioMute: island.toggleAudioMute
                setDefaultAudioSink: island.setDefaultAudioSink
                setDefaultAudioSource: island.setDefaultAudioSource
                micVolume: island.micVolume
                micMuted: island.micMuted
                setMicVolume: island.setMicVolume
                toggleMicMute: island.toggleMicMute
                sendCommand: island.sendCommand
                openTrayMenu: island.openTrayMenu
                windows: island.windows
                onLockRequested: {
                    island.closePanel();
                    island.lockRequested();
                }
                onCloseRequested: island.closePanel()
                onFocusRestoreRequested: island.forceActiveFocus()
            }
        }

        PanelSlot {
            owner: island.panels.media
            targetWidth: mediaPanel.preferredWidth - 44
            targetHeight: mediaPanel.preferredHeight - 66

            IslandMediaPanel {
                id: mediaPanel
                anchors.fill: parent
                isOpen: island.panelOwner === island.panels.media
                theme: notchTheme
                mediaPlayer: island.mediaPlayer
                pinnedPlayer: island.pinnedPlayer
                audioSink: island.sink
                audioSinks: island.audioSinks
                audioVolume: island.audioVolume
                audioMuted: island.audioMuted
                setAudioVolume: island.setAudioVolume
                toggleAudioMute: island.toggleAudioMute
                setDefaultAudioSink: island.setDefaultAudioSink
                onCloseRequested: island.closePanel()
                onFocusRestoreRequested: island.forceActiveFocus()
            }
        }

        PanelSlot {
            owner: island.panels.theme
            targetWidth: themePanel.preferredWidth - 44
            targetHeight: themePanel.preferredHeight - 66

            IslandThemePanel {
                id: themePanel
                anchors.fill: parent
                isOpen: island.panelOwner === island.panels.theme
                theme: notchTheme
                onCloseRequested: island.closePanel()
                nightMode: displayState.nightMode
                nightEffectActive: displayState.nightEffectActive
                nightKelvin: displayState.nightKelvin
                nightGamma: displayState.nightGamma
                scheduleAuto: displayState.scheduleAuto
                scheduleStart: displayState.scheduleStart
                scheduleEnd: displayState.scheduleEnd
                paperMode: displayState.paperMode
                paperStyle: displayState.paperStyle
                paperStrength: displayState.paperStrength
                toggleNightMode: island.toggleNightMode
                updateDisplayState: displayState.updateDisplayState
                sendCommand: island.sendCommand
                onFocusRestoreRequested: island.forceActiveFocus()
            }
        }
    }
}
