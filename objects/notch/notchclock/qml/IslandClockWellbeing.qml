// Wellbeing main page. Three states of one card:
//   - setup: a session name (required), a length and the start button;
//   - running: the countdown, the session name and the only two actions that
//     make sense while it runs, `+1 min` and `Stop` (or `Skip break`);
//   - awaiting: a timer ended and the rules say Manual, so one start button.
// Below the card two rows open the Focus (history, rules) and Screen time
// sub-views. The timer itself lives in `IslandWellbeing.qml`.
import QtQuick
import "../../../uikit/qml"

Item {
    id: page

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
        NotchCard {
            theme: page.theme
            height: panel.wellbeingCardHeight

            Column {
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 10

                Item {
                    width: parent.width
                    height: 64

                    NotchRingGauge {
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
                                        color: index < filled ? theme.accent : "transparent"
                                        border.width: index < filled ? 0 : 1.5
                                        border.color: index === filled && wb.phase === "focus" ? theme.accent : theme.softTrack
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

                    NotchIconButton {
                        visible: !wb.running
                        theme: page.theme
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "play"
                        tone: "accent"
                        emphasis: true
                        size: 32
                        available: wb.awaiting === "break" || wb.canStart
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
        NotchCard {
            theme: page.theme
            height: 2 * 36 + 16

            Column {
                x: 12
                y: 8
                width: parent.width - 24
                NotchListRow {
                    theme: page.theme
                    icon: "bolt"
                    title: "Focus"
                    detail: panel.focusSummary
                    clickable: true
                    focused: panel.wbFocus === 1
                    onClicked: panel.pushView("focus")
                    NotchGlyph { name: "chevron_right"; size: 14; color: page.theme.fgMuted }
                }
                NotchListRow {
                    theme: page.theme
                    icon: "activity"
                    title: "Screen time"
                    detail: panel.screenSummary
                    clickable: true
                    focused: panel.wbFocus === 2
                    onClicked: panel.pushView("screentime")
                    NotchGlyph { name: "chevron_right"; size: 14; color: page.theme.fgMuted }
                }
            }
        }
    }
}
