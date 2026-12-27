// Bento Soft-Fill Media Panel for the AMOLED notch.
//
// Two tabs on the rail of one page card (UI database entry `surfaces`):
//   0. Now Playing — Cover hero (real art, title/artist, waveform) fused with
//      an attached controls card (seek scrubber + shuffle / previous /
//      play-pause / next / repeat), then a slim volume slider whose device
//      link opens the Output tab. With no player the hero stands alone as a
//      fully rounded "Nothing Playing" state above the volume card.
//   1. Output & Players — PipeWire sink picker plus the MPRIS player picker
//      (an "Automatic" row first, then each player), both rendered by the
//      shared `NotchControlAudioList`.
//
// Transport is one UiIconBar track (shuffle, previous, play/pause, next, repeat).
//
// Keyboard: `Space` play/pause (mute on the volume row, where `Enter` opens
// Output), `←/→` seek (or move along the transport row,
// or adjust volume, depending on the focused row), `↑/↓` move between rows,
// `N`/`P` next/previous, `M` mute, `S` shuffle, `R` repeat, `O` output.
import QtQuick
import Quickshell.Services.Mpris
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: panel

    required property var theme
    property bool isOpen: false
    property var mediaPlayer: null
    property var audioSink: null
    property var audioSinks: []
    property real audioVolume: 0
    property bool audioMuted: false
    property var setAudioVolume: v => {}
    property var toggleAudioMute: () => {}
    property var setDefaultAudioSink: node => {}
    // Player pinned from the Players list (null = automatic selection).
    property var pinnedPlayer: null

    signal closeRequested()
    signal focusRestoreRequested()
    // Emitted when the user pins a specific MPRIS player (null = automatic).
    signal playerPicked(var player)

    // --- Tabs ---
    readonly property int tabNow: 0
    readonly property int tabOutput: 1
    readonly property var tabIcons: ["music_note", "volume_up"]
    readonly property var tabLabels: ["Now Playing", "Output"]
    property int tabIndex: tabNow
    property int viewSlideDir: 1
    property bool hintsExpanded: false
    // The panel has no drill-down sub-views: Island routes Tab / digits itself.
    readonly property bool inSubView: false

    // --- Keyboard focus (:focus-visible) ---
    // Hidden on open until the first nav key; cleared by pointer move/click.
    property bool keyNav: false
    property point lastPointerPos: Qt.point(-1, -1)
    // Now Playing rows: 0 scrubber, 1 transport (or Output row when idle), 2 volume.
    readonly property int rowScrub: 0
    readonly property int rowTransport: 1
    readonly property int rowVolume: 2
    property int focusRow: -1
    // Transport columns: 0 shuffle, 1 previous, 2 play/pause, 3 next, 4 repeat.
    property int transportCol: -1
    // Output tab: sinks first, then players, as one flat list.
    property int listFocus: -1

    function clearKeyNav() {
        keyNav = false;
        focusRow = -1;
        transportCol = -1;
        listFocus = -1;
    }

    function notePointerMove(p) {
        if (lastPointerPos.x >= 0 && (Math.abs(p.x - lastPointerPos.x) > 2 || Math.abs(p.y - lastPointerPos.y) > 2)) {
            if (keyNav) clearKeyNav();
        }
        lastPointerPos = p;
    }

    // --- Derived media state ---
    readonly property var players: Mpris.players.values
    // Players list rows: an "Automatic" entry first, then every MPRIS player.
    readonly property var autoEntry: ({ auto: true })
    readonly property bool pinned: pinnedPlayer !== null && players.indexOf(pinnedPlayer) >= 0
    readonly property var playerRows: {
        const rows = [];
        if (players.length > 0) {
            rows.push(autoEntry);
            for (let i = 0; i < players.length; i++) rows.push(players[i]);
        }
        return rows;
    }
    readonly property bool mediaPresent: mediaPlayer !== null
    readonly property bool playing: mediaPlayer
        ? mediaPlayer.playbackState === MprisPlaybackState.Playing
        : false
    readonly property string artUrl: mediaPlayer && mediaPlayer.trackArtUrl
        ? String(mediaPlayer.trackArtUrl) : ""
    readonly property string playerLabel: mediaPlayer && mediaPlayer.identity
        ? String(mediaPlayer.identity) : "Media"
    readonly property bool canSeek: !!(mediaPlayer
        && mediaPlayer.canSeek
        && mediaPlayer.positionSupported
        && mediaPlayer.lengthSupported
        && mediaPlayer.length > 0)
    readonly property bool canShuffle: !!(mediaPlayer && mediaPlayer.shuffleSupported)
    readonly property bool canRepeat: !!(mediaPlayer && mediaPlayer.loopSupported)
    readonly property bool shuffleOn: !!(mediaPlayer && mediaPlayer.shuffle)
    readonly property bool repeatOn: !!(mediaPlayer
        && mediaPlayer.loopState !== MprisLoopState.None)
    readonly property bool repeatTrack: !!(mediaPlayer
        && mediaPlayer.loopState === MprisLoopState.Track)
    readonly property string sinkName: {
        if (!audioSink) return "Default output";
        return audioSink.nickname || audioSink.description || "Default output";
    }
    readonly property string headerSubtitle: {
        if (tabIndex === tabOutput) return "Output · " + sinkName;
        if (!mediaPresent) return "Idle · " + sinkName;
        return playerLabel + " · " + (playing ? "Playing" : "Paused");
    }

    // --- Data-driven sizing (Island sizes the notch from these, never from
    //     a child's implicitHeight) ---
    readonly property real heroHeight: 124
    readonly property real controlsHeight: 92
    readonly property real volumeHeight: 48
    // Idle (no player): the hero stands alone, fully rounded, above the volume card.
    readonly property real nowBodyHeight: heroHeight + (mediaPresent ? controlsHeight : 0) + 8 + volumeHeight
    readonly property real sinkListHeight: sinkList.contentHeight
    readonly property real playerListHeight: playerList.contentHeight
    readonly property real outputBodyHeight: sinkListHeight + 6 + playerListHeight
    readonly property real bodyHeight: tabIndex === tabNow ? nowBodyHeight : outputBodyHeight
    // Card: 6 + header + body + 6 (what `UiPageCard` computes from `bodyHeight`).
    readonly property real pageCardHeight: 6 + NotchMetrics.panelHeaderHeight + bodyHeight + 6

    // Shortcut rows: only the keys that do something in the current state
    // (tab, focused row, player capabilities).
    function chunkRows(list, size) {
        const rows = [];
        for (let i = 0; i < list.length; i += size) rows.push(list.slice(i, i + size));
        return rows;
    }

    readonly property var hintRows: {
        if (tabIndex === tabOutput) {
            return [[
                { key: "↑↓", label: "Move" },
                { key: "↵", label: "Select" },
                { key: "⇥", label: "Now" },
                { key: "Esc", label: "Back" }
            ]];
        }
        if (!mediaPresent) {
            return [[
                { key: "␣", label: "Mute" },
                { key: "←→", label: "Volume" },
                { key: "↵", label: "Output" },
                { key: "⇥", label: "Tabs" }
            ]];
        }
        const rows = [];
        if (focusRow === rowVolume) {
            rows.push([
                { key: "␣", label: "Mute" },
                { key: "←→", label: "Volume" },
                { key: "↵", label: "Output" },
                { key: "↑↓", label: "Row" }
            ]);
        } else if (focusRow === rowScrub) {
            const first = [{ key: "␣", label: "Play" }];
            if (canSeek) first.push({ key: "←→", label: "Seek" });
            first.push({ key: "↑↓", label: "Row" });
            rows.push(first);
        } else {
            rows.push([
                { key: "␣", label: "Play" },
                { key: "←→", label: "Move" },
                { key: "↵", label: "Select" },
                { key: "↑↓", label: "Row" }
            ]);
        }
        const more = [];
        if (mediaPlayer.canGoNext) more.push({ key: "N", label: "Next" });
        if (mediaPlayer.canGoPrevious) more.push({ key: "P", label: "Prev" });
        more.push({ key: "M", label: "Mute" });
        if (canShuffle) more.push({ key: "S", label: "Shuffle" });
        if (canRepeat) more.push({ key: "R", label: "Repeat" });
        more.push({ key: "O", label: "Output" });
        more.push({ key: "⇥", label: "Tabs" });
        return rows.concat(chunkRows(more, 4));
    }
    readonly property real hintHeight: NotchFormat.hintFooterHeight(hintRows.length, hintsExpanded)

    // 392 plus the 44 the rail takes with its spacing, for both pages.
    readonly property real preferredWidth: 436
    // Vertical chrome in Island.qml: topMargin (44) + bottomMargin (22) = 66.
    readonly property real preferredHeight: 66 + pageCardHeight + 10 + hintHeight

    // --- Playback position ---
    // Mpris position only notifies on seeks and track boundaries; a 1s tick
    // keeps the scrubber and timestamps moving while playing and visible.
    property date now: new Date()
    onIsOpenChanged: if (isOpen) now = new Date()
    Timer {
        interval: 1000
        running: panel.isOpen && panel.playing
        repeat: true
        onTriggered: {
            if (panel.mediaPlayer) panel.mediaPlayer.positionChanged();
            panel.now = new Date();
        }
    }

    property bool scrubbing: false
    property real scrubRatio: 0
    // Keeps the dragged ratio on screen until Mpris reports the new position.
    property bool seekPending: false
    Timer {
        id: seekSettle
        interval: 500
        onTriggered: panel.seekPending = false
    }

    readonly property real trackLength: {
        const p = panel.mediaPlayer;
        return (p && p.lengthSupported && p.length > 0) ? p.length : 0;
    }

    readonly property real trackPosition: {
        panel.now;
        const p = panel.mediaPlayer;
        if (!p || !p.positionSupported || trackLength <= 0) return 0;
        return Math.min(trackLength, Math.max(0, p.position));
    }

    readonly property real progress: {
        if (scrubbing || seekPending) return scrubRatio;
        if (trackLength <= 0) return 0;
        return Math.min(1, Math.max(0, trackPosition / trackLength));
    }

    // --- Actions ---
    function togglePlay() {
        const p = mediaPlayer;
        if (!p) return;
        if (playing) p.pause();
        else p.play();
    }

    function nextTrack() {
        if (mediaPlayer && mediaPlayer.canGoNext) mediaPlayer.next();
    }

    function previousTrack() {
        if (mediaPlayer && mediaPlayer.canGoPrevious) mediaPlayer.previous();
    }

    function toggleShuffle() {
        if (canShuffle) mediaPlayer.shuffle = !mediaPlayer.shuffle;
    }

    // Off → playlist → single track → off.
    function cycleRepeat() {
        if (!canRepeat) return;
        const s = mediaPlayer.loopState;
        if (s === MprisLoopState.None) mediaPlayer.loopState = MprisLoopState.Playlist;
        else if (s === MprisLoopState.Playlist) mediaPlayer.loopState = MprisLoopState.Track;
        else mediaPlayer.loopState = MprisLoopState.None;
    }

    function seekTo(ratio) {
        if (!canSeek) return;
        scrubRatio = Math.min(1, Math.max(0, ratio));
        seekPending = true;
        seekSettle.restart();
        mediaPlayer.position = scrubRatio * trackLength;
    }

    function seekBy(seconds) {
        if (!canSeek || trackLength <= 0) return;
        seekTo((trackPosition + seconds) / trackLength);
    }

    function adjustVolume(delta) {
        setAudioVolume(Math.min(1, Math.max(0, audioVolume + delta)));
    }

    function pickSink(index) {
        if (index >= 0 && index < audioSinks.length) setDefaultAudioSink(audioSinks[index]);
    }

    // Row 0 is "Automatic" (unpin), the rest are the players in order.
    function pickPlayer(index) {
        if (index < 0 || index >= playerRows.length) return;
        const row = playerRows[index];
        playerPicked(row.auto ? null : row);
    }

    // Keep the Output tab focus inside the list when devices come and go, and
    // scroll the focused row into view.
    function clampListFocus() {
        const total = audioSinks.length + playerRows.length;
        listFocus = Math.max(0, Math.min(listFocus, total - 1));
    }
    onPlayerRowsChanged: clampListFocus()
    onAudioSinksChanged: clampListFocus()
    onListFocusChanged: {
        if (listFocus < 0) return;
        if (listFocus < audioSinks.length) sinkList.listView.positionViewAtIndex(listFocus, ListView.Contain);
        else playerList.listView.positionViewAtIndex(listFocus - audioSinks.length, ListView.Contain);
    }

    // Without a player only the volume row exists, so keep focus on it when navigating.
    onMediaPresentChanged: {
        if (!mediaPresent && keyNav) focusRow = rowVolume;
    }

    function activateTransport(col) {
        if (!mediaPresent) return;
        if (col === 0) toggleShuffle();
        else if (col === 1) previousTrack();
        else if (col === 2) togglePlay();
        else if (col === 3) nextTrack();
        else cycleRepeat();
    }

    // --- Tab API (called by Island.qml) ---
    function currentSinkIndex() {
        if (audioSink) {
            for (let i = 0; i < audioSinks.length; i++) {
                if (audioSinks[i].id === audioSink.id) return i;
            }
        }
        return 0;
    }

    function openTab(i) {
        const idx = (i >= 0 && i < tabIcons.length) ? i : tabNow;
        if (idx !== tabIndex) viewSlideDir = idx > tabIndex ? 1 : -1;
        tabIndex = idx;
        clearKeyNav();
        focusRestoreRequested();
    }

    function selectTab(i) {
        if (i < 0 || i >= tabIcons.length) return;
        openTab(i);
    }

    function cycleTab(dir) {
        openTab((tabIndex + dir + tabIcons.length) % tabIcons.length);
    }

    function onClosed() {
        clearKeyNav();
        scrubbing = false;
        hintsExpanded = false;
    }

    // Escape on the Output tab steps back to Now Playing before closing.
    function handleEscape() {
        if (tabIndex === tabOutput) {
            openTab(tabNow);
            return true;
        }
        return false;
    }

    function moveRow(dir) {
        const rows = mediaPresent ? [rowScrub, rowTransport, rowVolume] : [rowVolume];
        const at = rows.indexOf(focusRow);
        const next = Math.min(rows.length - 1, Math.max(0, (at < 0 ? 0 : at) + dir));
        focusRow = rows[next];
    }

    function handleKeyPressed(event) {
        const k = event.key;
        if ((k === Qt.Key_Question || event.text === "?") && !event.isAutoRepeat) {
            hintsExpanded = !hintsExpanded;
            return true;
        }

        // --- Output tab: flat list over sinks then players ---
        if (tabIndex === tabOutput) {
            const total = audioSinks.length + playerRows.length;
            if (k === Qt.Key_Down || k === Qt.Key_Up) {
                if (total === 0) return true;
                if (!keyNav || listFocus < 0) {
                    keyNav = true;
                    listFocus = Math.max(0, Math.min(currentSinkIndex(), total - 1));
                    return true;
                }
                const step = k === Qt.Key_Down ? 1 : -1;
                listFocus = (listFocus + step + total) % total;
                return true;
            }
            if (k === Qt.Key_Return || k === Qt.Key_Enter || k === Qt.Key_Space) {
                if (listFocus < 0) {
                    keyNav = true;
                    listFocus = Math.max(0, Math.min(currentSinkIndex(), total - 1));
                    return true;
                }
                if (listFocus < audioSinks.length) pickSink(listFocus);
                else pickPlayer(listFocus - audioSinks.length);
                return true;
            }
            return false;
        }

        // --- Now Playing ---
        // On the volume row Space mutes and Enter opens the Output tab, like
        // the Control Center volume slider; elsewhere Space is play/pause.
        if (k === Qt.Key_Space) {
            if (!event.isAutoRepeat) {
                if (focusRow === rowVolume || !mediaPresent) toggleAudioMute();
                else togglePlay();
            }
            return true;
        }
        // One-shot actions ignore auto-repeat (holding N must not skip tracks).
        if (k === Qt.Key_N) { if (!event.isAutoRepeat) nextTrack(); return true; }
        if (k === Qt.Key_P) { if (!event.isAutoRepeat) previousTrack(); return true; }
        if (k === Qt.Key_M) { if (!event.isAutoRepeat) toggleAudioMute(); return true; }
        if (k === Qt.Key_S) { if (!event.isAutoRepeat) toggleShuffle(); return true; }
        if (k === Qt.Key_R) { if (!event.isAutoRepeat) cycleRepeat(); return true; }
        if (k === Qt.Key_O) { if (!event.isAutoRepeat) openTab(tabOutput); return true; }

        if (k === Qt.Key_Down || k === Qt.Key_Up) {
            if (!keyNav || focusRow < 0) {
                keyNav = true;
                focusRow = mediaPresent ? rowTransport : rowVolume;
                if (mediaPresent) transportCol = 2;
                return true;
            }
            moveRow(k === Qt.Key_Down ? 1 : -1);
            if (focusRow === rowTransport && transportCol < 0) transportCol = 2;
            return true;
        }
        if (k === Qt.Key_Left || k === Qt.Key_Right) {
            const dir = k === Qt.Key_Right ? 1 : -1;
            if (!keyNav || focusRow < 0) {
                keyNav = true;
                focusRow = mediaPresent ? rowTransport : rowVolume;
                if (mediaPresent) transportCol = 2;
                else adjustVolume(dir * 0.05);
                return true;
            }
            if (focusRow === rowScrub) seekBy(dir * 5);
            else if (focusRow === rowVolume) adjustVolume(dir * 0.05);
            else if (mediaPresent) transportCol = Math.min(4, Math.max(0, (transportCol < 0 ? 2 : transportCol) + dir));
            return true;
        }
        if (k === Qt.Key_Return || k === Qt.Key_Enter) {
            if (!mediaPresent || focusRow === rowVolume) openTab(tabOutput);
            else if (focusRow === rowScrub) togglePlay();
            else activateTransport(transportCol < 0 ? 2 : transportCol);
            return true;
        }
        return false;
    }

    HoverHandler {
        onPointChanged: panel.notePointerMove(point.position)
    }

    // The page card with the rail, and the shortcut footer under it.
    UiPageCard {
        id: pageChrome
        width: parent.width
        theme: panel.theme
        title: "Media"
        subtitle: panel.headerSubtitle
        bodyHeight: panel.bodyHeight
        railItems: [
            { icon: panel.tabIcons[0], name: panel.tabLabels[0] },
            { icon: panel.tabIcons[1], name: panel.tabLabels[1] }
        ]
        currentIndex: panel.tabIndex
        onTabSelected: idx => panel.openTab(idx)
        onCloseClicked: panel.closeRequested()
    }

    UiHintFooter {
        y: pageChrome.height + 10
        width: parent.width
        theme: panel.theme
        expanded: panel.hintsExpanded
        onToggleRequested: panel.hintsExpanded = !panel.hintsExpanded
        rows: panel.hintRows
    }

    Column {
        anchors.fill: parent
        topPadding: pageChrome.contentY
        spacing: 0

        Item {
            x: pageChrome.contentX
            width: pageChrome.contentWidth
            height: panel.bodyHeight
            clip: true

            // =================================================================
            // TAB 0: NOW PLAYING (cover hero + attached controls + volume)
            // =================================================================
            NotchViewPane {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: panel.nowBodyHeight
                active: panel.tabIndex === panel.tabNow
                slideDirection: panel.viewSlideDir

                Column {
                    anchors.fill: parent
                    spacing: 8

                    // --- Fused block: hero on top, controls card attached ---
                    Item {
                        width: parent.width
                        height: panel.heroHeight + (panel.mediaPresent ? panel.controlsHeight : 0)

                        // Hero. The art is taller than the clip so only the
                        // top corners stay rounded and the controls card can
                        // butt against the flat bottom edge.
                        Item {
                            id: hero
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            height: panel.heroHeight
                            clip: true

                            readonly property bool onArt: panel.mediaPresent && heroArt.ready
                            readonly property string titleText: panel.mediaPresent
                                ? (panel.mediaPlayer.trackTitle || panel.mediaPlayer.identity || "Now Playing")
                                : "Nothing Playing"
                            readonly property string detailText: panel.mediaPresent
                                ? (panel.mediaPlayer.trackArtist || "")
                                : "Start a player and it shows up here"
                            readonly property bool waveRuns: panel.playing && panel.isOpen && panel.tabIndex === panel.tabNow

                            Rectangle {
                                width: parent.width
                                height: panel.heroHeight + (panel.mediaPresent ? 12 : 0)
                                radius: 6
                                color: panel.mediaPresent ? theme.softAccent : theme.sectionFill
                            }

                            Rectangle {
                                visible: !hero.onArt
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                // Below the waveform pill when a player is present.
                                anchors.verticalCenterOffset: panel.mediaPresent ? 12 : 0
                                width: 38
                                height: 38
                                radius: 6
                                color: theme.softIconWell

                                UiIcon {
                                    anchors.centerIn: parent
                                    theme: panel.theme
                                    name: panel.mediaPresent ? "music_note" : "headphones"
                                    color: theme.fgMuted
                                    size: 20
                                }
                            }

                            UiMediaArt {
                                id: heroArt
                                width: parent.width
                                height: panel.heroHeight + 12
                                theme: panel.theme
                                placeholder: false
                                artRadius: 6
                                // Decoded only while the panel is open.
                                source: panel.mediaPresent && panel.isOpen ? panel.artUrl : ""
                                opacity: panel.playing ? 1.0 : 0.62

                                Behavior on opacity {
                                    NumberAnimation { duration: 260; easing.type: Easing.OutCubic }
                                }
                            }

                            // Over artwork the text and the waveform share an opaque plate (entry `cover-plate`).
                            UiCoverPlate {
                                visible: hero.onArt
                                x: 6
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 6
                                maxWidth: parent.width - 12
                                theme: panel.theme
                                title: hero.titleText
                                detail: hero.detailText
                                playing: panel.playing
                                animate: hero.waveRuns
                                keyed: panel.keyNav && panel.tabIndex === panel.tabNow && panel.focusRow === panel.rowScrub
                            }

                            // Without artwork: the waveform at the top right, the text on the card.
                            Rectangle {
                                visible: panel.mediaPresent && !hero.onArt
                                anchors.top: parent.top
                                anchors.topMargin: 12
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                width: heroWave.width + 16
                                height: 28
                                radius: 6
                                color: theme.softIconWell

                                UiWaveform {
                                    id: heroWave
                                    anchors.centerIn: parent
                                    theme: panel.theme
                                    playing: panel.playing
                                    animate: hero.waveRuns && !hero.onArt
                                }
                            }

                            Column {
                                visible: !hero.onArt
                                anchors.left: parent.left
                                anchors.leftMargin: 12
                                anchors.right: parent.right
                                anchors.rightMargin: 12
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 12
                                spacing: 3

                                Text {
                                    width: parent.width
                                    text: hero.titleText
                                    color: theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: 16
                                    font.weight: Font.Bold
                                    elide: Text.ElideRight
                                }

                                Text {
                                    width: parent.width
                                    text: hero.detailText
                                    color: theme.fgMuted
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                    font.weight: Font.Medium
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // Controls card, attached to the hero (top corners
                        // hidden by the clip, side borders continue the hero).
                        Item {
                            id: ctrlCard
                            // Its controls take the section fill (white in a light section).
                            readonly property bool uiSection: true
                            visible: panel.mediaPresent
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: hero.bottom
                            height: panel.controlsHeight
                            clip: true

                            Rectangle {
                                y: -12
                                width: parent.width
                                height: panel.controlsHeight + 12
                                radius: 6
                                color: theme.sectionFill
                            }

                            // Soft outer focus-within rail (entry `interaction-states`).
                            Rectangle {
                                visible: panel.keyNav && panel.tabIndex === panel.tabNow
                                    && (panel.focusRow === panel.rowScrub || panel.focusRow === panel.rowTransport)
                                x: 0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 2
                                height: Math.max(12, parent.height - 24)
                                radius: 1
                                color: theme.accent
                                opacity: 0.35
                            }

                            // --- Active media: scrubber + transport ---
                            Column {
                                visible: panel.mediaPresent
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 6

                                UiScrubber {
                                    width: parent.width
                                    theme: panel.theme
                                    ratio: panel.progress
                                    readonly property real seconds: (panel.scrubbing || panel.seekPending)
                                        ? panel.scrubRatio * panel.trackLength
                                        : panel.trackPosition
                                    leftTime: panel.trackLength > 0 ? NotchFormat.mediaTime(seconds) : "--:--"
                                    rightTime: panel.trackLength > 0 ? "-" + NotchFormat.mediaTime(Math.max(0, panel.trackLength - seconds)) : "--:--"
                                    canSeek: panel.canSeek
                                    playing: panel.playing
                                    focused: panel.keyNav && panel.tabIndex === panel.tabNow && panel.focusRow === panel.rowScrub
                                    animateFill: !panel.scrubbing && !panel.seekPending
                                    onDragged: r => {
                                        panel.scrubbing = true;
                                        panel.scrubRatio = r;
                                    }
                                    onReleased: r => {
                                        panel.scrubbing = false;
                                        panel.seekTo(r);
                                    }
                                    onCanceled: panel.scrubbing = false
                                }

                                Item {
                                    width: parent.width
                                    height: 44

                                    UiIconBar {
                                        anchors.centerIn: parent
                                        theme: panel.theme
                                        focusedIndex: panel.keyNav && panel.focusRow === panel.rowTransport ? panel.transportCol : -1
                                        items: [
                                            { icon: "shuffle", toggled: panel.shuffleOn, available: panel.canShuffle, label: "Shuffle", keys: "S" },
                                            { icon: "skip_previous", available: !!(panel.mediaPlayer && panel.mediaPlayer.canGoPrevious), label: "Previous", keys: "P" },
                                            { icon: panel.playing ? "pause" : "play_arrow", highlight: true, label: panel.playing ? "Pause" : "Play", keys: "Space" },
                                            { icon: "skip_next", available: !!(panel.mediaPlayer && panel.mediaPlayer.canGoNext), label: "Next", keys: "N" },
                                            { icon: "repeat", toggled: panel.repeatOn, badge: panel.repeatTrack ? "1" : "", available: panel.canRepeat, label: "Repeat", keys: "R" }
                                        ]
                                        onActivated: i => panel.activateTransport(i)
                                    }
                                }
                            }
                        }
                    }

                    // --- Volume (shared slider; device link opens Output) ---
                    // A section, like the Control Center sliders.
                    UiSection {
                        readonly property bool focused: panel.keyNav && panel.tabIndex === panel.tabNow
                            && panel.focusRow === panel.rowVolume
                        theme: panel.theme
                        width: parent.width
                        height: panel.volumeHeight
                        color: focused ? theme.sectionActive : theme.sectionFill

                        UiSlider {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            theme: panel.theme
                            icon: panel.audioMuted || panel.audioVolume <= 0.001 ? "volume_off" : "volume_up"
                            label: "Volume"
                            detailText: panel.sinkName
                            detailClickable: true
                            value: panel.audioVolume
                            muted: panel.audioMuted
                            canMute: true
                            highlighted: parent.focused
                            onValueEdited: v => panel.setAudioVolume(v)
                            onIconClicked: panel.toggleAudioMute()
                            onDetailClicked: panel.openTab(panel.tabOutput)
                        }
                    }
                }
            }

            // =================================================================
            // TAB 1: OUTPUT & PLAYERS
            // =================================================================
            NotchControlAudioList {
                id: sinkList
                anchors.left: parent.left
                anchors.right: parent.right
                y: 0
                height: contentHeight
                theme: panel.theme
                title: "Output device"
                asSection: true
                maxRows: 4
                active: panel.tabIndex === panel.tabOutput
                slideDirection: panel.viewSlideDir
                devices: panel.audioSinks
                defaultDevice: panel.audioSink
                iconName: "volume_up"
                emptyText: "No audio outputs available"
                fallbackName: "Audio Output"
                viewFocused: panel.keyNav && panel.tabIndex === panel.tabOutput
                focusIndex: panel.listFocus
                onDeviceClicked: (device, index) => {
                    panel.clearKeyNav();
                    panel.setDefaultAudioSink(device);
                }
            }

            NotchControlAudioList {
                id: playerList
                anchors.left: parent.left
                anchors.right: parent.right
                y: sinkList.contentHeight + 6
                height: contentHeight
                theme: panel.theme
                title: "Players"
                asSection: true
                maxRows: 3
                active: panel.tabIndex === panel.tabOutput
                slideDirection: panel.viewSlideDir
                devices: panel.playerRows
                // The check sits on "Automatic" unless a player is pinned.
                defaultDevice: panel.playerRows.length === 0 ? null
                    : (panel.pinned ? panel.pinnedPlayer : panel.autoEntry)
                iconName: "music_note"
                emptyText: "No players running"
                fallbackName: "Player"
                labelOf: p => p.auto
                    ? "Automatic" + (panel.mediaPlayer && !panel.pinned
                        ? " · " + (panel.mediaPlayer.identity || "Player") : "")
                    : (p.identity || "Player") + (p.trackTitle ? " · " + p.trackTitle : "")
                // Plain-object rows ("Automatic") lose identity in the list model.
                sameDevice: (a, b) => a === b || (!!a.auto && !!b.auto)
                viewFocused: panel.keyNav && panel.tabIndex === panel.tabOutput
                focusIndex: panel.listFocus - panel.audioSinks.length
                onDeviceClicked: (device, index) => {
                    panel.clearKeyNav();
                    panel.pickPlayer(index);
                }
            }
        }
    }
}
