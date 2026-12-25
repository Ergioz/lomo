// Wellbeing main page. Three states of one card:
//   - setup: a session name (required), a length and the start button;
//   - running: the countdown, the session name and the only two actions that
//     make sense while it runs, `+1 min` and `Stop` (or `Skip break`);
//   - awaiting: a timer ended and the rules say Manual, so one start button.
// Below the card two rows open the Focus (history, rules) and Screen time
// sub-views. The timer itself lives in `IslandWellbeing.qml`.
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: page

    // Row under the pointer in the sub-view card (0 none, 1 Focus, 2 Screen time).
    property int hoverRow: 0

    // A real pointer move (over 2px, not the jitter of a panel sliding under it) hides the keyboard focus.
    HoverHandler {
        property point last: Qt.point(-1, -1)
        onPointChanged: {
            const p = point.scenePosition;
            if (last.x >= 0 && Math.abs(p.x - last.x) + Math.abs(p.y - last.y) > 2) page.panel.wbKeyNav = false;
            last = p;
        }
        onHoveredChanged: if (!hovered) last = Qt.point(-1, -1)
    }

    required property var panel
    readonly property var theme: panel.theme
    readonly property var wb: panel.wellbeing

    readonly property var presets: [15, 25, 45, 60]
    readonly property bool setupShown: !wb.running && wb.awaiting !== "break"

    // Focus the name field whenever the setup page appears (after the pane
    // slide-in has made it visible).
    function focusName() {
        nameField.focusDeferred(() => page.setupShown && panel.isOpen && panel.view === "" && panel.tabIndex === panel.tabWellbeing && panel.wbFocus === 0);
    }

    Component.onCompleted: focusName()

    Connections {
        target: panel
        function onWellbeingFocusRequested() { page.focusName(); }
        function onViewChanged() { page.focusName(); }
        function onIsOpenChanged() { page.focusName(); }
    }

    Connections {
        target: wb
        function onPhaseChanged() {
            // The name field hides while a timer runs: hand the keys back.
            if (wb.running) panel.focusRestoreRequested();
            page.focusName();
        }
        function onAwaitingChanged() { page.focusName(); }
    }

    function startNow() {
        if (wb.awaiting === "break") wb.startAwaited();
        else if (wb.awaiting === "focus") wb.startAwaited();
        else wb.startFocus();
    }


    Column {
        anchors.fill: parent
        spacing: 8

        // ---- Timer card ----
        Rectangle {
            width: parent.width
            height: panel.wellbeingCardHeight
            radius: 12
            color: theme.softCard

            Column {
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 10 // audit-ok: backlog

                Item {
                    width: parent.width
                    height: 64

                    UiRingGauge {
                        id: ring
                        theme: page.theme
                        diameter: 64
                        strokeWidth: 6
                        plain: true
                        tint: wb.phase === "break" || wb.awaiting === "break" ? theme.secondary : theme.accent
                        percent: wb.running ? wb.fraction * 100 : 100
                        label: wb.running ? NotchFormat.timer(wb.remaining)
                            : wb.awaiting === "break" ? NotchFormat.timer((wb.nextBreakLong ? wb.rules.longBreakMinutes : wb.rules.breakMinutes) * 60)
                            : NotchFormat.timer(wb.draftMinutes * 60)
                        labelSize: 14
                    }

                    // Running: phase, name and the two actions.
                    Column {
                        visible: wb.running
                        x: 76
                        width: parent.width - 76
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Row {
                            spacing: 8
                            Text {
                                text: wb.pausedByIdle ? "Paused · idle" : wb.phase === "break" ? (wb.longBreak ? "Long break" : "Short break") : "Focus"
                                color: wb.phase === "break" ? theme.secondary : theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 6
                                Repeater {
                                    model: wb.cycleLength
                                    Rectangle {
                                        required property int index
                                        readonly property int filled: wb.phase === "break" && wb.longBreak ? wb.cycleLength : wb.dotsDone
                                        width: 8
                                        height: 8
                                        radius: 4
                                        // Done: accent; the one in progress: accent at half; to come: track.
                                        color: index < filled ? theme.accent
                                            : index === filled && wb.phase === "focus" ? Qt.rgba(theme.accent.r, theme.accent.g, theme.accent.b, 0.5)
                                            : theme.softTrack
                                    }
                                }
                            }
                        }
                        Text {
                            width: parent.width
                            text: wb.phase === "break" ? "Next: " + wb.sessionName : wb.sessionName
                            elide: Text.ElideRight
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontBody
                        }
                        Row {
                            spacing: 6
                            NotchPill { theme: page.theme; label: "+1 min"; inCard: true; onClicked: wb.addMinute() }
                            NotchPill {
                                theme: page.theme
                                inCard: true
                                label: wb.phase === "break" ? "Skip break" : "Stop"
                                danger: wb.phase === "focus"
                                onClicked: wb.phase === "break" ? wb.skipBreak() : wb.stopFocus()
                            }
                        }
                    }

                    // Setup: caption and length presets.
                    Column {
                        visible: page.setupShown
                        x: 76
                        width: parent.width - 76 - 40
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Text {
                            text: wb.awaiting === "focus" ? "Break over · next focus" : "New focus"
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                        Row {
                            spacing: 6
                            Repeater {
                                model: page.presets
                                NotchPill {
                                    required property int modelData
                                    theme: page.theme
                                    label: modelData
                                    active: wb.draftMinutes === modelData
                                    inCard: wb.draftMinutes !== modelData
                                    onClicked: wb.setDraftMinutes(modelData)
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "min"
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                            }
                        }
                    }

                    // Awaiting a Manual break start.
                    Column {
                        visible: !wb.running && wb.awaiting === "break"
                        x: 76
                        width: parent.width - 76 - 40
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        Text {
                            text: "Session complete · " + wb.sessionName
                            width: parent.width
                            elide: Text.ElideRight
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Row {
                            spacing: 6
                            NotchPill { theme: page.theme; label: "Skip break"; inCard: true; onClicked: wb.skipAwaitedBreak() }
                        }
                    }

                    UiIconButton {
                        visible: !wb.running
                        theme: page.theme
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "play_arrow"
                        label: wb.awaiting === "break" ? "Start break" : "Start focus"
                        tone: "accent"
                        dense: false
                        enabled: wb.awaiting === "break" || wb.canStart
                        onClicked: page.startNow()
                    }
                }

                NotchTextField {
                    id: nameField
                    visible: page.setupShown
                    width: parent.width
                    theme: page.theme
                    icon: "edit"
                    placeholder: "Name this focus to start"
                    maximumLength: 80
                    placeholderWhenFocused: true
                    text: wb.draftName
                    onEdited: wb.draftName = text
                    onAccepted: page.startNow()
                    onDownPressed: panel.wbMove(1)
                    onEscaped: { panel.focusRestoreRequested(); }
                }
            }
        }

        // ---- Sub-view rows ----
        Rectangle {
            width: parent.width
            height: 2 * 36 + 16
            radius: 12
            color: theme.softCard

            Column {
                anchors.centerIn: parent
                width: parent.width - 16
                spacing: 6
                UiListRow {
                    theme: page.theme
                    icon: "bolt"
                    title: "Focus"
                    detail: panel.focusSummary
                    current: page.hoverRow === 1
                    keyboardFocused: panel.wbKeyNav && panel.wbFocus === 1
                    onPointerMoved: page.hoverRow = 1
                    onPointerLeft: page.hoverRow = 0
                    onClicked: {
                        panel.wbKeyNav = false;
                        panel.pushView("focus");
                    }
                    UiIcon { theme: page.theme; name: "chevron_right"; size: 16; color: page.theme.fgMuted }
                }
                UiListRow {
                    theme: page.theme
                    icon: "monitoring"
                    title: "Screen time"
                    detail: panel.screenSummary
                    current: page.hoverRow === 2
                    keyboardFocused: panel.wbKeyNav && panel.wbFocus === 2
                    onPointerMoved: page.hoverRow = 2
                    onPointerLeft: page.hoverRow = 0
                    onClicked: {
                        panel.wbKeyNav = false;
                        panel.pushView("screentime");
                    }
                    UiIcon { theme: page.theme; name: "chevron_right"; size: 16; color: page.theme.fgMuted }
                }
            }
        }
    }
}
