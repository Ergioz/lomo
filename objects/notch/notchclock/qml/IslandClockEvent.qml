// New event form (third level under Calendar): title, date, start and end
// time (15-minute steps), all-day switch and the target calendar. Enter in the
// title saves; the check button saves; the close button cancels. The event is
// written by the daemon as a plain `.ics` file in the chosen calendar.
import QtQuick
import "../../../uikit/qml"

Item {
    id: form

    required property var panel
    readonly property var theme: panel.theme

    property string dateKey: panel.activeDay
    property int startMin: 9 * 60
    property int endMin: 10 * 60
    property bool allDay: false
    property string calendarId: panel.calendars.length > 0 ? panel.calendars[0].id : "personal"
    // -1 = title input, 0 = Date, 1 = From, 2 = To, 3 = All day, 4 = Calendar.
    property int focusRow: -1
    readonly property bool valid: titleInput.text.trim() !== ""

    Component.onCompleted: {
        panel.eventHandler = form;
        resetFor(panel.activeDay);
        titleInput.focusDeferred(() => panel.isOpen && panel.view === "event" && form.focusRow === -1);
    }
    Component.onDestruction: if (panel.eventHandler === form) panel.eventHandler = null

    // Start at the next full hour when the day is today.
    function resetFor(dayKey) {
        dateKey = dayKey;
        let start = 9 * 60;
        if (dayKey === panel.localTodayKey) start = Math.min(22 * 60, (Math.floor(NotchDates.localMinutes(panel.nowMs) / 60) + 1) * 60);
        startMin = start;
        endMin = start + 60;
        allDay = false;
        focusRow = -1;
        titleInput.text = "";
        titleInput.focusField();
    }

    function moveFocus(dir) {
        let next = focusRow + dir;
        if (allDay && (next === 1 || next === 2)) next = dir > 0 ? 3 : 0;
        if (next < -1) next = -1;
        if (next > 4) next = 4;
        focusRow = next;
        if (focusRow === -1) titleInput.focusField();
        else panel.focusRestoreRequested();
    }

    function stepCalendar(dir) {
        const cals = panel.calendars.length > 0 ? panel.calendars : [{ id: "personal", name: "Personal" }];
        const idx = cals.findIndex(c => c.id === calendarId);
        calendarId = cals[((idx >= 0 ? idx : 0) + dir + cals.length) % cals.length].id;
    }

    function onKey(event) {
        const k = event.key;
        if (k === Qt.Key_Down) { moveFocus(1); return true; }
        if (k === Qt.Key_Up) { moveFocus(-1); return true; }
        if (k === Qt.Key_Left || k === Qt.Key_Right) {
            const dir = k === Qt.Key_Right ? 1 : -1;
            if (focusRow === 0) dateKey = NotchDates.addDays(dateKey, dir);
            else if (focusRow === 1 && !allDay) stepStart(dir * 15);
            else if (focusRow === 2 && !allDay) stepEnd(dir * 15);
            else if (focusRow === 3) allDay = !allDay;
            else if (focusRow === 4) stepCalendar(dir);
            return true;
        }
        if (k === Qt.Key_Space && focusRow === 3) { allDay = !allDay; return true; }
        if (k === Qt.Key_Return || k === Qt.Key_Enter) { save(); return true; }
        return false;
    }

    Connections {
        target: panel
        function onViewChanged() {
            if (panel.view === "event") form.resetFor(panel.activeDay);
        }
    }

    function save() {
        if (!valid) return;
        panel.addEvent({
            calendar: calendarId,
            title: titleInput.text.trim(),
            date: dateKey,
            start: NotchDates.hhmm(startMin),
            end: NotchDates.hhmm(endMin % 1440),
            allDay: allDay
        });
    }

    function stepStart(delta) {
        const next = Math.max(0, Math.min(23 * 60 + 45, startMin + delta));
        const len = endMin - startMin;
        startMin = next;
        endMin = Math.min(24 * 60 + 15, next + Math.max(15, len));
    }

    function stepEnd(delta) {
        endMin = Math.max(startMin + 15, Math.min(24 * 60 + 15, endMin + delta));
    }

    component FormRow: Item {
        id: fr
        property string label: ""
        property bool focused: false
        default property alias content: slot.data
        width: parent ? parent.width : 300
        height: 30
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -4
            anchors.rightMargin: -4
            radius: 8
            color: theme.softClear
            border.width: fr.focused ? 1.5 : 0
            border.color: theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 64
            text: fr.label
            color: fr.focused ? theme.fg : theme.fgMuted
            font.family: theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontBody
            font.weight: fr.focused ? Font.DemiBold : Font.Normal
        }
        Row {
            id: slot
            x: 64
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
        }
    }

    Column {
        anchors.fill: parent
        spacing: 8

        Rectangle {
            width: parent.width
            height: 12 + 40 + 8 + 5 * 30 + 4 * 4 + 12
            radius: 14
            gradient: theme.cardGradient
            border.width: 1
            border.color: theme.softBorder

            Column {
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 4

                NotchTextField {
                    id: titleInput
                    width: parent.width
                    height: 40
                    theme: form.theme
                    fontSize: 13
                    maximumLength: 200
                    placeholder: "Event title"
                    placeholderWhenFocused: true
                    onHasFocusChanged: if (hasFocus) form.focusRow = -1
                    onKeyPressed: event => {
                        if (event.key === Qt.Key_Down) {
                            form.moveFocus(1);
                            event.accepted = true;
                        }
                    }
                    onAccepted: form.save()
                    onEscaped: {
                        if (text !== "") text = "";
                        else panel.popView();
                    }
                }
                Item { width: 1; height: 4 }

                FormRow {
                    label: "Date"
                    focused: form.focusRow === 0
                    NotchIconButton { theme: form.theme; icon: "chevron_left"; size: 26; onClicked: form.dateKey = NotchDates.addDays(form.dateKey, -1) }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 96
                        horizontalAlignment: Text.AlignHCenter
                        text: NotchDates.shortDate(form.dateKey)
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    NotchIconButton { theme: form.theme; icon: "chevron_right"; size: 26; onClicked: form.dateKey = NotchDates.addDays(form.dateKey, 1) }
                }
                FormRow {
                    label: "From"
                    focused: form.focusRow === 1
                    opacity: form.allDay ? 0.38 : 1.0
                    NotchIconButton { theme: form.theme; icon: "chevron_left"; size: 26; available: !form.allDay; onClicked: form.stepStart(-15) }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 96
                        horizontalAlignment: Text.AlignHCenter
                        text: NotchDates.hhmm(form.startMin)
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    NotchIconButton { theme: form.theme; icon: "chevron_right"; size: 26; available: !form.allDay; onClicked: form.stepStart(15) }
                }
                FormRow {
                    label: "To"
                    focused: form.focusRow === 2
                    opacity: form.allDay ? 0.38 : 1.0
                    NotchIconButton { theme: form.theme; icon: "chevron_left"; size: 26; available: !form.allDay; onClicked: form.stepEnd(-15) }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 96
                        horizontalAlignment: Text.AlignHCenter
                        text: NotchDates.hhmm(form.endMin) + (form.endMin >= 1440 ? " +1" : "")
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    NotchIconButton { theme: form.theme; icon: "chevron_right"; size: 26; available: !form.allDay; onClicked: form.stepEnd(15) }
                }
                FormRow {
                    label: "All day"
                    focused: form.focusRow === 3
                    NotchToggleSwitch {
                        theme: form.theme
                        checked: form.allDay
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: form.allDay = !form.allDay
                        }
                    }
                }
                FormRow {
                    label: "Calendar"
                    focused: form.focusRow === 4
                    Repeater {
                        model: panel.calendars.length > 0 ? panel.calendars : [{ id: "personal", name: "Personal" }]
                        NotchPill {
                            required property var modelData
                            theme: form.theme
                            label: modelData.name
                            active: form.calendarId === modelData.id
                            inCard: true
                            onClicked: form.calendarId = modelData.id
                        }
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: 32
            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 80
                visible: panel.notice !== ""
                text: panel.notice
                color: theme.warning
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
                elide: Text.ElideRight
            }
            Row {
                anchors.right: parent.right
                spacing: 6
                NotchIconButton { theme: form.theme; icon: "close"; onClicked: panel.popView() }
                NotchIconButton {
                    theme: form.theme
                    icon: "check"
                    tone: "accent"
                    emphasis: true
                    available: form.valid
                    onClicked: form.save()
                }
            }
        }
    }
}
