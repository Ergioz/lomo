// New event form (third level under Calendar): title, date, start and end
// time (15-minute steps), all-day switch and the target calendar. Cancel, save
// and the save error sit in the title field; Enter in the title saves. The event is
// written by the daemon as a plain `.ics` file in the chosen calendar.
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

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
    // The row focus shows only after the first Up/Down; a pointer move over 2px or a click hides it.
    property bool keyNav: false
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
        keyNav = false;
        titleInput.text = "";
        titleInput.focusField();
    }

    function moveFocus(dir) {
        // A hidden row focus comes back where it was, without moving.
        if (!keyNav && focusRow >= 0) {
            keyNav = true;
            return;
        }
        keyNav = true;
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
            if (!keyNav) return true;
            const dir = k === Qt.Key_Right ? 1 : -1;
            if (focusRow === 0) dateKey = NotchDates.addDays(dateKey, dir);
            else if (focusRow === 1 && !allDay) stepStart(dir * 15);
            else if (focusRow === 2 && !allDay) stepEnd(dir * 15);
            else if (focusRow === 3) allDay = !allDay;
            else if (focusRow === 4) stepCalendar(dir);
            return true;
        }
        if (k === Qt.Key_Space && keyNav && focusRow === 3) { allDay = !allDay; return true; }
        if (k === Qt.Key_Return || k === Qt.Key_Enter) { save(); return true; }
        return false;
    }

    // A real pointer move (over 2px, not the jitter of a panel sliding under it) or a click hides the row focus.
    HoverHandler {
        property point last: Qt.point(-1, -1)
        onPointChanged: {
            const p = point.scenePosition;
            if (last.x >= 0 && Math.abs(p.x - last.x) + Math.abs(p.y - last.y) > 2) form.keyNav = false;
            last = p;
        }
        onHoveredChanged: if (!hovered) last = Qt.point(-1, -1)
    }
    TapHandler { onTapped: form.keyNav = false }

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
        readonly property bool uiCurrent: focused
        // Disabled row (All day on): half opacity, the controls inside are unavailable.
        property bool dimmed: false
        default property alias content: slot.data
        width: parent ? parent.width : 300
        height: 30
        Rectangle {
            anchors.fill: parent
            anchors.leftMargin: -4
            anchors.rightMargin: -4
            radius: 6
            color: fr.focused ? theme.sectionCurrent : theme.sectionFill
            Rectangle {
                visible: fr.focused
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: Math.max(12, parent.height - 24)
                radius: 1
                color: theme.accent
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 64
            text: fr.label
            opacity: fr.dimmed ? 0.5 : 1.0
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

        UiSection {
            width: parent.width
            height: panel.eventBodyHeight
            theme: form.theme

            Column {
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 4

                UiTextField {
                    id: titleInput
                    width: parent.width
                    theme: form.theme
                    message: panel.notice
                    trailingInset: 58
                    onEdited: panel.notice = ""
                    maximumLength: 200
                    placeholder: "Event title"
                    placeholderWhenFocused: true
                    onHasFocusChanged: if (hasFocus) form.focusRow = -1
                    onDownPressed: form.moveFocus(1)
                    onAccepted: form.save()
                    onEscaped: {
                        if (text !== "") text = "";
                        else panel.popView();
                    }

                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        UiIconButton { theme: form.theme; icon: "close"; label: "Cancel"; onClicked: panel.popView() }
                        UiIconButton { theme: form.theme; icon: "check"; label: "Save event"; tone: "accent"; enabled: form.valid; onClicked: form.save() }
                    }
                }
                Item { width: 1; height: 4 }

                FormRow {
                    label: "Date"
                    focused: form.keyNav && form.focusRow === 0
                    NotchIconButton { theme: form.theme; icon: "chevron_left"; size: 26; label: "Previous day"; onClicked: form.dateKey = NotchDates.addDays(form.dateKey, -1) }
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
                    NotchIconButton { theme: form.theme; icon: "chevron_right"; size: 26; label: "Next day"; onClicked: form.dateKey = NotchDates.addDays(form.dateKey, 1) }
                }
                FormRow {
                    label: "From"
                    focused: form.keyNav && form.focusRow === 1
                    dimmed: form.allDay
                    NotchIconButton { theme: form.theme; icon: "chevron_left"; size: 26; label: "Earlier"; available: !form.allDay; onClicked: form.stepStart(-15) }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: form.allDay ? 0.5 : 1.0
                        width: 96
                        horizontalAlignment: Text.AlignHCenter
                        text: NotchDates.hhmm(form.startMin)
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    NotchIconButton { theme: form.theme; icon: "chevron_right"; size: 26; label: "Later"; available: !form.allDay; onClicked: form.stepStart(15) }
                }
                FormRow {
                    label: "To"
                    focused: form.keyNav && form.focusRow === 2
                    dimmed: form.allDay
                    NotchIconButton { theme: form.theme; icon: "chevron_left"; size: 26; label: "Earlier"; available: !form.allDay; onClicked: form.stepEnd(-15) }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        opacity: form.allDay ? 0.5 : 1.0
                        width: 96
                        horizontalAlignment: Text.AlignHCenter
                        text: NotchDates.hhmm(form.endMin) + (form.endMin >= 1440 ? " +1" : "")
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    NotchIconButton { theme: form.theme; icon: "chevron_right"; size: 26; label: "Later"; available: !form.allDay; onClicked: form.stepEnd(15) }
                }
                FormRow {
                    label: "All day"
                    focused: form.keyNav && form.focusRow === 3
                    UiSwitch {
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
                    focused: form.keyNav && form.focusRow === 4
                    UiSegmented {
                        readonly property var cals: panel.calendars.length > 0 ? panel.calendars : [{ id: "personal", name: "Personal" }]
                        theme: form.theme
                        hPad: 8
                        items: cals.map(c => c.name)
                        currentIndex: cals.findIndex(c => c.id === form.calendarId)
                        onItemSelected: index => form.calendarId = cals[index].id
                    }
                }
            }
        }
    }
}
