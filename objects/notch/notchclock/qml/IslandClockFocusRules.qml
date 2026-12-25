// Rules segment of the Focus sub-view: what the app does for you, each row
// saying what happens (title) and when (the detail: on hover for a switch row,
// a second line for an Auto/Manual row). Changes
// are saved by the daemon and applied by `IslandWellbeing.qml`:
//   - while a focus runs: mute notifications, pause when idle, look-away;
//   - when a timer ends: Auto or Manual for the break and the next focus, and
//     the break lengths;
//   - on a schedule: start a focus at a time, on chosen days, with a name.
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Column {
    id: rules

    required property var panel
    readonly property var theme: panel.theme
    readonly property var wb: panel.wellbeing

    spacing: 6

    function stepRule(key, delta, lo, hi) {
        wb.setRule(key, Math.max(lo, Math.min(hi, wb.rules[key] + delta)));
    }

    function stepSchedule(key, delta, lo, hi) {
        wb.setSchedule(key, Math.max(lo, Math.min(hi, wb.rules.schedule[key] + delta)));
    }

    function toggleDay(i) {
        const days = wb.rules.schedule.days.slice();
        days[i] = !days[i];
        wb.setSchedule("days", days);
    }

    // A rule: a switch, and an optional value pill that cycles through choices.
    // The detail shows while the pointer is over the row.
    component Rule: UiListRow {
        id: rule
        property bool checked: false
        property string value: ""
        signal toggled()
        signal valueClicked()

        theme: rules.theme
        active: checked
        onPointerMoved: current = true
        onPointerLeft: current = false
        onClicked: toggled()

        NotchPill {
            visible: rule.value !== ""
            theme: rules.theme
            inCard: true
            compact: true
            label: rule.value
            onClicked: rule.valueClicked()
        }
        UiSwitch {
            theme: rules.theme
            checked: rule.checked
        }
    }

    // Two-way choice (Auto | Manual) with a title and a detail line.
    component ModeRow: Item {
        id: mode
        property string title: ""
        property string detail: ""
        property int current: 0
        signal chosen(int index)
        width: parent ? parent.width : 300
        height: 42
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text { text: mode.title; color: rules.theme.fg; font.family: rules.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontBody; font.weight: Font.Medium }
            Text { text: mode.detail; color: rules.theme.fgMuted; font.family: rules.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontMicro }
        }
        UiSegmented {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 136
            theme: rules.theme
            items: ["Auto", "Manual"]
            currentIndex: mode.current
            onItemSelected: i => mode.chosen(i)
        }
    }

    // A number with arrows on both sides.
    component Stepper: Row {
        id: stepper
        property string label: ""
        property string value: ""
        signal less()
        signal more()
        spacing: 6
        Text { anchors.verticalCenter: parent.verticalCenter; width: 74; text: stepper.label; color: rules.theme.fgMuted; font.family: rules.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontCaption }
        UiIconButton { theme: rules.theme; anchors.verticalCenter: parent.verticalCenter; icon: "chevron_left"; label: "Less"; onClicked: stepper.less() } // audit-ok: tooltip is the label of both arrows (the audit trips on the card widths)
        Text { anchors.verticalCenter: parent.verticalCenter; width: 56; horizontalAlignment: Text.AlignHCenter; text: stepper.value; color: rules.theme.fg; font.family: rules.theme.uiFontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
        UiIconButton { theme: rules.theme; anchors.verticalCenter: parent.verticalCenter; icon: "chevron_right"; label: "More"; onClicked: stepper.more() }
    }

    Rectangle {
        width: parent.width
        radius: 12
        color: rules.theme.softCard
        height: whileColumn.implicitHeight + 24
        Column {
            id: whileColumn
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 3
            UiSectionLabel { theme: rules.theme; text: "While a focus runs"; bottomPadding: 4 }
            Rule {
                icon: "suspend"
                title: "Mute notifications"
                detail: "Held until the focus ends, then summarised"
                checked: wb.rules.muteNotifications
                onToggled: wb.setRule("muteNotifications", !wb.rules.muteNotifications)
            }
            Rule {
                icon: "clock"
                title: "Pause the timer"
                detail: "when you have no input for"
                checked: wb.rules.pauseWhenIdle
                value: wb.rules.idleMinutes + " min"
                onToggled: wb.setRule("pauseWhenIdle", !wb.rules.pauseWhenIdle)
                onValueClicked: {
                    const opts = [1, 2, 5, 10];
                    wb.setRule("idleMinutes", opts[(opts.indexOf(wb.rules.idleMinutes) + 1) % opts.length]);
                }
            }
            Rule {
                icon: "sun"
                title: "Remind me to look away"
                detail: "every 20 min, for 20 s"
                checked: wb.rules.lookAway
                onToggled: wb.setRule("lookAway", !wb.rules.lookAway)
            }
        }
    }

    Rectangle {
        width: parent.width
        radius: 12
        color: rules.theme.softCard
        height: endColumn.implicitHeight + 24
        Column {
            id: endColumn
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 3
            UiSectionLabel { theme: rules.theme; text: "When a timer ends"; bottomPadding: 4 }
            ModeRow {
                title: "Start the break"
                detail: "Auto starts it, Manual waits for you"
                current: wb.rules.autoStartBreak ? 0 : 1
                onChosen: i => wb.setRule("autoStartBreak", i === 0)
            }
            ModeRow {
                title: "Start the next focus"
                detail: "after the break ends"
                current: wb.rules.autoStartFocus ? 0 : 1
                onChosen: i => wb.setRule("autoStartFocus", i === 0)
            }
            Item { width: 1; height: 4 }
            Stepper { label: "Break"; value: wb.rules.breakMinutes + " min"; onLess: rules.stepRule("breakMinutes", -1, 1, 60); onMore: rules.stepRule("breakMinutes", 1, 1, 60) }
            Stepper { label: "Long break"; value: wb.rules.longBreakMinutes + " min"; onLess: rules.stepRule("longBreakMinutes", -5, 1, 90); onMore: rules.stepRule("longBreakMinutes", 5, 1, 90) }
            Stepper { label: "Long every"; value: wb.rules.longBreakEvery + " focus"; onLess: rules.stepRule("longBreakEvery", -1, 2, 8); onMore: rules.stepRule("longBreakEvery", 1, 2, 8) }
        }
    }

    Rectangle {
        width: parent.width
        radius: 12
        color: rules.theme.softCard
        height: schedColumn.implicitHeight + 24
        Column {
            id: schedColumn
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 8
            UiSectionLabel { theme: rules.theme; text: "On a schedule" }
            Rule {
                icon: "play"
                title: "Start a focus by itself"
                detail: "within 5 min of the time; skipped if a timer runs"
                checked: wb.rules.schedule.enabled
                onToggled: wb.setSchedule("enabled", !wb.rules.schedule.enabled)
            }
            Stepper {
                label: "At"
                value: NotchDates.hhmm(wb.rules.schedule.minuteOfDay)
                onLess: rules.stepSchedule("minuteOfDay", -5, 0, 1439)
                onMore: rules.stepSchedule("minuteOfDay", 5, 0, 1439)
            }
            Row {
                spacing: 4
                Text { anchors.verticalCenter: parent.verticalCenter; width: 74; text: "On"; color: rules.theme.fgMuted; font.family: rules.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontCaption }
                Repeater {
                    model: ["M", "T", "W", "T", "F", "S", "S"]
                    NotchPill {
                        required property string modelData
                        required property int index
                        theme: rules.theme
                        compact: true
                        label: modelData
                        active: wb.rules.schedule.days[index]
                        inCard: !wb.rules.schedule.days[index]
                        onClicked: rules.toggleDay(index)
                    }
                }
            }
            Stepper {
                label: "Length"
                value: wb.rules.schedule.minutes + " min"
                onLess: rules.stepSchedule("minutes", -5, 5, 180)
                onMore: rules.stepSchedule("minutes", 5, 5, 180)
            }
            Row {
                spacing: 6
                width: parent.width
                Text { anchors.verticalCenter: parent.verticalCenter; width: 74; text: "Session"; color: rules.theme.fgMuted; font.family: rules.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontCaption }
                UiTextField {
                    id: schedName
                    width: parent.width - 80
                    theme: rules.theme
                    icon: "edit"
                    placeholder: "Session name"
                    maximumLength: 80
                    text: wb.rules.schedule.name
                    onEdited: nameSave.restart()
                    onAccepted: { nameSave.stop(); wb.setSchedule("name", text); panel.focusRestoreRequested(); }
                    onEscaped: panel.focusRestoreRequested()
                }
                Timer {
                    id: nameSave
                    interval: 700
                    onTriggered: wb.setSchedule("name", schedName.text)
                }
            }
            Row {
                spacing: 6
                UiIcon { anchors.verticalCenter: parent.verticalCenter; theme: rules.theme; name: "calendar_today"; size: 16; color: rules.theme.accent }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: wb.nextRunText !== ""
                        ? "Next: " + wb.nextRunText + " · \"" + (wb.rules.schedule.name !== "" ? wb.rules.schedule.name : "Focus") + "\" · " + wb.rules.schedule.minutes + " min"
                        : "Schedule is off"
                    color: rules.theme.fg
                    font.family: rules.theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                }
            }
        }
    }
}
