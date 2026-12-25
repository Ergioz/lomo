// Calendar sub-view of the clock panel: Agenda, Day timeline and Tasks, a quick
// add field (plain language: "dinner tomorrow 20:00") and a plus button for
// the full New event form. Events and tasks are local `.ics` files read by the
// daemon; nothing here talks to an account.
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: cal

    required property var panel
    readonly property var theme: panel.theme

    function calendarTone(id) {
        for (let i = 0; i < panel.calendars.length; i++) if (panel.calendars[i].id === id) return i % 2;
        return 0;
    }

    function calendarName(id) {
        for (let i = 0; i < panel.calendars.length; i++) if (panel.calendars[i].id === id) return panel.calendars[i].name;
        return id;
    }

    function dayCaption(key) {
        const prefix = key === panel.todayKey ? "Today"
            : key === NotchDates.addDays(panel.todayKey, 1) ? "Tomorrow"
            : NotchDates.dayShort[NotchDates.weekday(key)];
        const date = NotchDates.parseKey(key);
        return prefix + " · " + date.d + " " + NotchDates.monthShort[date.m0];
    }

    function timeRange(item) {
        return item.allDay ? "All day" : NotchDates.hhmm(item.startMin);
    }

    function runQuickAdd(text) {
        const parsed = NotchDates.parseQuickAdd(text, panel.activeDay);
        if (!parsed) {
            panel.notice = "Write a title, e.g. dinner tomorrow 20:00";
            return false;
        }
        panel.addEvent({
            calendar: "",
            title: parsed.title,
            date: parsed.date,
            start: parsed.start,
            end: parsed.end,
            allDay: parsed.allDay
        });
        return true;
    }

    function runTaskAdd(text) {
        const parsed = NotchDates.parseQuickAdd(text, panel.todayKey);
        if (parsed && parsed.start === "" && parsed.date !== panel.todayKey) panel.addTask(parsed.title, parsed.date);
        else panel.addTask(text.trim(), "");
        return true;
    }

    // A real pointer move (over 2px, not the jitter of a panel sliding under it) hides the keyboard focus.
    HoverHandler {
        property point last: Qt.point(-1, -1)
        onPointChanged: {
            const p = point.scenePosition;
            if (last.x >= 0 && Math.abs(p.x - last.x) + Math.abs(p.y - last.y) > 2) cal.panel.calendarKeyNav = false;
            last = p;
        }
        onHoveredChanged: if (!hovered) last = Qt.point(-1, -1)
    }

    Connections {
        target: panel
        function onQuickAddFocusRequested() {
            if (panel.calendarSeg === 0) agendaQuick.focusField();
            else if (panel.calendarSeg === 2) tasksQuick.focusField();
        }
    }

    // Quick-add field (Agenda and Tasks).
    component QuickAdd: UiTextField {
        id: quick
        property bool forTasks: false
        width: parent ? parent.width : 300
        theme: cal.theme
        icon: "add"
        onAccepted: {
            if (text.trim() === "") return;
            const ok = quick.forTasks ? cal.runTaskAdd(text) : cal.runQuickAdd(text);
            if (ok) text = "";
        }
        onEscaped: {
            if (text !== "") text = "";
            else panel.focusRestoreRequested();
        }
    }

    Column {
        anchors.fill: parent
        spacing: 8

        Row {
            width: parent.width
            spacing: 8
            NotchSegmentedControl {
                width: parent.width - 38
                theme: cal.theme
                tabs: ["Agenda", "Day", "Tasks"]
                currentIndex: panel.calendarSeg
                onTabSelected: i => {
                    panel.calendarSeg = i;
                    panel.listFocus = 0;
                    panel.calendarKeyNav = false;
                }
            }
            NotchIconButton {
                anchors.verticalCenter: parent.verticalCenter
                theme: cal.theme
                icon: "plus"
                label: panel.calendarSeg === 2 ? "Add task" : "Add event"
                tone: "accent"
                emphasis: true
                onClicked: {
                    if (panel.calendarSeg === 2) tasksQuick.focusField();
                    else {
                        if (panel.selectedDay === "") panel.selectedDay = panel.todayKey;
                        panel.pushView("event");
                    }
                }
            }
        }

        Item {
            width: parent.width
            height: parent.height - panel.segmentHeight - 8

            // ---------------- Agenda ----------------
            NotchViewPane {
                anchors.fill: parent
                active: panel.calendarSeg === 0
                slideDirection: 1

                Column {
                    anchors.fill: parent
                    spacing: 8

                    QuickAdd {
                        id: agendaQuick
                        placeholder: "Quick add: dinner tomorrow 20:00"
                    }

                    Text {
                        visible: panel.notice !== ""
                        width: parent.width
                        text: panel.notice
                        color: theme.warning
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        wrapMode: Text.WordWrap
                    }

                    Flickable {
                        width: parent.width
                        height: parent.height - 46 - (panel.notice !== "" ? 20 : 0)
                        contentHeight: agendaColumn.implicitHeight
                        clip: true
                        interactive: contentHeight > height
                        boundsBehavior: Flickable.StopAtBounds

                        Column {
                            id: agendaColumn
                            width: parent.width
                            spacing: 8

                            Rectangle {
                                visible: panel.agendaDays.length === 0
                                width: parent.width
                                height: 96
                                radius: 12
                                color: theme.softCard
                                Column {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    UiIcon { anchors.horizontalCenter: parent.horizontalCenter; theme: cal.theme; name: "calendar_today"; size: 20; color: theme.fgMuted }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: panel.calendarError !== "" ? panel.calendarError : "Nothing planned"
                                        color: theme.fg
                                        font.family: theme.uiFontFamily
                                        font.pixelSize: 12
                                    }
                                    Text {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        visible: panel.calendarError === ""
                                        text: "Add one above or with the plus"
                                        color: theme.fgMuted
                                        font.family: theme.uiFontFamily
                                        font.pixelSize: NotchMetrics.fontCaption
                                    }
                                }
                            }

                            Repeater {
                                model: panel.agendaDays
                                Rectangle {
                                    id: dayCard
                                    required property var modelData
                                    required property int index
                                    // Index of this day's first item in the flat keyboard list.
                                    readonly property int firstFlat: {
                                        let n = 0;
                                        for (let i = 0; i < index; i++) n += panel.agendaDays[i].items.length;
                                        return n;
                                    }
                                    width: agendaColumn.width
                                    height: 12 + 14 + modelData.items.length * 40 + 6
                                    radius: 12
                                    color: theme.softCard

                                    Column {
                                        x: 12
                                        y: 12
                                        width: parent.width - 24
                                        UiSectionLabel {
                                            height: 14
                                            theme: cal.theme
                                            text: cal.dayCaption(dayCard.modelData.key)
                                        }
                                        Repeater {
                                            model: dayCard.modelData.items
                                            Rectangle {
                                                id: row
                                                required property var modelData
                                                required property int index
                                                readonly property bool focused: panel.calendarKeyNav && panel.listFocus === dayCard.firstFlat + index
                                                readonly property bool rowHovered: rowMouse.containsMouse || eventTrashBtn.hovered
                                                width: parent.width
                                                height: 40
                                                radius: 6
                                                color: (focused || rowHovered) ? theme.softHover : theme.softClear
                                                scale: rowMouse.pressed ? 0.98 : 1.0
                                                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                                                MouseArea {
                                                    id: rowMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        panel.calendarKeyNav = false;
                                                        panel.listFocus = dayCard.firstFlat + row.index;
                                                    }
                                                }
                                                Rectangle {
                                                    anchors.fill: parent
                                                    radius: parent.radius
                                                    visible: rowMouse.pressed
                                                    color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                                                }
                                                Rectangle {
                                                    visible: row.focused
                                                    x: 0
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: 2
                                                    height: Math.max(12, parent.height - 24)
                                                    radius: 1
                                                    color: theme.accent
                                                }

                                                Column {
                                                    x: 6
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: 40
                                                    Text {
                                                        text: cal.timeRange(row.modelData)
                                                        color: theme.fg
                                                        font.family: theme.uiFontFamily
                                                        font.pixelSize: NotchMetrics.fontBody
                                                        font.weight: Font.DemiBold
                                                    }
                                                    Text {
                                                        visible: !row.modelData.allDay
                                                        text: NotchDates.hhmm(row.modelData.endMin)
                                                        color: theme.fgMuted
                                                        font.family: theme.uiFontFamily
                                                        font.pixelSize: NotchMetrics.fontMicro
                                                    }
                                                }
                                                Rectangle {
                                                    x: 52
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: 3
                                                    height: 24
                                                    radius: 1.5
                                                    color: cal.calendarTone(row.modelData.event.calendar) === 1 ? theme.secondary : theme.accent
                                                }
                                                Column {
                                                    x: 64
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    width: parent.width - 64 - 34
                                                    Text {
                                                        width: parent.width
                                                        text: row.modelData.event.title
                                                        color: theme.fg
                                                        font.family: theme.uiFontFamily
                                                        font.pixelSize: 12
                                                        elide: Text.ElideRight
                                                    }
                                                    Text {
                                                        width: parent.width
                                                        text: cal.calendarName(row.modelData.event.calendar)
                                                            + (row.modelData.event.location ? " · " + row.modelData.event.location : "")
                                                            + (row.modelData.event.recurring ? " · repeats" : "")
                                                        color: theme.fgMuted
                                                        font.family: theme.uiFontFamily
                                                        font.pixelSize: NotchMetrics.fontCaption
                                                        elide: Text.ElideRight
                                                    }
                                                }
                                                NotchIconButton {
                                                    id: eventTrashBtn
                                                    visible: (row.focused || row.rowHovered) && row.modelData.event.removable
                                                    anchors.right: parent.right
                                                    anchors.rightMargin: 4
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    theme: cal.theme
                                                    icon: "delete"
                                                    label: "Delete event"
                                                    tone: "danger"
                                                    size: 26
                                                    onClicked: panel.deleteEvent(row.modelData.event.uid)
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---------------- Day ----------------
            NotchViewPane {
                anchors.fill: parent
                active: panel.calendarSeg === 1
                slideDirection: 1

                Column {
                    anchors.fill: parent
                    spacing: 8

                    // Week strip: picks the day shown below.
                    Rectangle {
                        width: parent.width
                        height: 66
                        radius: 12
                        color: theme.softCard
                        Row {
                            anchors.fill: parent
                            anchors.margins: 6
                            Repeater {
                                model: 7
                                Rectangle {
                                    id: dayCell
                                    required property int index
                                    readonly property string key: NotchDates.addDays(NotchDates.mondayOf(panel.activeDay), index)
                                    readonly property bool isActive: key === panel.activeDay
                                    width: (parent.width) / 7
                                    height: parent.height
                                    radius: 6
                                    color: isActive ? theme.softAccent : dayMouse.containsMouse ? theme.softHover : theme.softClear
                                    scale: dayMouse.pressed ? 0.98 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                                    Rectangle {
                                        anchors.fill: parent
                                        radius: parent.radius
                                        visible: dayMouse.pressed
                                        color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                                    }
                                    Column {
                                        anchors.centerIn: parent
                                        spacing: 3
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: NotchDates.dayLetters[dayCell.index]
                                            color: dayCell.isActive ? theme.accent : theme.fgMuted
                                            font.family: theme.uiFontFamily
                                            font.pixelSize: NotchMetrics.fontMicro
                                        }
                                        Text {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            text: NotchDates.parseKey(dayCell.key).d
                                            color: dayCell.key === panel.todayKey ? theme.accent : theme.fg
                                            font.family: theme.uiFontFamily
                                            font.pixelSize: 12
                                            font.weight: dayCell.key === panel.todayKey ? Font.Bold : Font.DemiBold
                                        }
                                        Row {
                                            anchors.horizontalCenter: parent.horizontalCenter
                                            height: 5
                                            spacing: 3
                                            Repeater {
                                                model: panel.dayMarks[dayCell.key] || []
                                                Rectangle {
                                                    required property int modelData
                                                    width: 3
                                                    height: 3
                                                    radius: 1.5
                                                    color: modelData === 1 ? theme.secondary : theme.accent
                                                }
                                            }
                                        }
                                    }
                                    MouseArea {
                                        id: dayMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: panel.selectDay(dayCell.key)
                                    }
                                }
                            }
                        }
                    }

                    // All-day events of the selected day.
                    Rectangle {
                        visible: panel.dayAllDay.length > 0
                        width: parent.width
                        height: 34
                        radius: 12
                        color: theme.softCard
                        Row {
                            x: 12
                            width: parent.width - 24
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            UiSectionLabel {
                                anchors.verticalCenter: parent.verticalCenter
                                theme: cal.theme
                                text: "All day"
                            }
                            Repeater {
                                model: panel.dayAllDay.slice(0, 2)
                                Text {
                                    required property var modelData
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(implicitWidth, 120)
                                    text: modelData.event.title
                                    color: theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                    elide: Text.ElideRight
                                }
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: panel.dayAllDay.length > 2
                                text: "+" + (panel.dayAllDay.length - 2)
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                            }
                        }
                    }

                    // Timeline 08:00 – 20:00.
                    Rectangle {
                        id: timeline
                        width: parent.width
                        height: panel.timelineHeight
                        radius: 12
                        color: theme.softCard
                        readonly property int hourHeight: 20
                        readonly property var timed: panel.dayEvents.filter(e => !e.allDay)
                        // Greedy lanes so overlapping events sit side by side.
                        readonly property var laid: {
                            const lanes = [];
                            const out = [];
                            for (let i = 0; i < timed.length; i++) {
                                let lane = 0;
                                while (lane < lanes.length && lanes[lane] > timed[i].startMin) lane++;
                                lanes[lane] = timed[i].endMin;
                                out.push({ item: timed[i], lane: lane });
                            }
                            const count = Math.min(3, Math.max(1, lanes.length));
                            return out.map(o => ({ item: o.item, lane: Math.min(o.lane, 2), count: count }));
                        }

                        Repeater {
                            model: 13
                            Item {
                                required property int index
                                x: 12
                                y: 12 + index * timeline.hourHeight
                                width: timeline.width - 24
                                height: 1
                                Text {
                                    y: -6
                                    text: NotchDates.pad(8 + parent.index) + ":00"
                                    color: theme.fgMuted
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontMicro
                                }
                                Rectangle {
                                    x: 34
                                    width: parent.width - 34
                                    height: 1
                                    color: theme.softTrack
                                }
                            }
                        }

                        Repeater {
                            model: timeline.laid
                            Rectangle {
                                id: block
                                required property var modelData
                                readonly property real startH: Math.max(0, (modelData.item.startMin - 480) / 60)
                                readonly property real endH: Math.min(12, (modelData.item.endMin - 480) / 60)
                                readonly property real laneWidth: (timeline.width - 24 - 40) / modelData.count
                                visible: endH > startH
                                x: 12 + 40 + modelData.lane * laneWidth
                                y: 12 + startH * timeline.hourHeight + 1
                                width: laneWidth - 2
                                height: Math.max(14, (endH - startH) * timeline.hourHeight - 2)
                                radius: 6
                                color: cal.calendarTone(modelData.item.event.calendar) === 1 ? theme.softPaper : theme.softAccent
                                clip: true
                                Rectangle {
                                    width: 3
                                    height: parent.height
                                    color: cal.calendarTone(block.modelData.item.event.calendar) === 1 ? theme.secondary : theme.accent
                                }
                                Text {
                                    x: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 14
                                    text: block.modelData.item.event.title
                                    color: theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // Current time (local) on today.
                        Rectangle {
                            readonly property real minutes: NotchDates.localMinutes(panel.nowMs)
                            visible: panel.activeDay === panel.localTodayKey && minutes >= 480 && minutes <= 1200
                            x: 12 + 36
                            y: 12 + (minutes - 480) / 60 * timeline.hourHeight
                            width: timeline.width - 24 - 36
                            height: 1.5
                            color: theme.danger
                            Rectangle {
                                x: -4
                                y: -3
                                width: 8
                                height: 8
                                radius: width / 2
                                color: theme.danger
                            }
                        }
                    }
                }
            }

            // ---------------- Tasks ----------------
            NotchViewPane {
                id: tasksPane
                anchors.fill: parent
                active: panel.calendarSeg === 2
                slideDirection: 1

                Column {
                    anchors.fill: parent
                    spacing: 8

                    QuickAdd {
                        id: tasksQuick
                        forTasks: true
                        placeholder: "Add a task: renew card fri"
                    }

                    Flickable {
                        width: parent.width
                        height: parent.height - 46
                        contentHeight: tasksCard.height
                        clip: true
                        interactive: contentHeight > height
                        boundsBehavior: Flickable.StopAtBounds

                        Rectangle {
                            id: tasksCard
                            width: parent.width
                            height: Math.max(80, 12 + panel.tasks.length * 36 + 12)
                            radius: 12
                            color: theme.softCard

                            Column {
                                anchors.centerIn: parent
                                visible: panel.tasks.length === 0
                                spacing: 6
                                UiIcon { anchors.horizontalCenter: parent.horizontalCenter; theme: cal.theme; name: "check"; size: 20; color: theme.fgMuted }
                                Text {
                                    text: "No tasks"
                                    color: theme.fgMuted
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                }
                            }

                            Column {
                                x: 12
                                y: 12
                                width: parent.width - 24
                                Repeater {
                                    model: panel.tasks
                                    Rectangle {
                                        id: taskRow
                                        required property var modelData
                                        required property int index
                                        readonly property bool focused: panel.calendarKeyNav && panel.listFocus === index
                                        readonly property bool rowHovered: taskMouse.containsMouse || taskTrashBtn.hovered
                                        width: parent.width
                                        height: 36
                                        radius: 6
                                        color: (focused || rowHovered) ? theme.softHover : theme.softClear
                                        scale: taskMouse.pressed ? 0.98 : 1.0
                                        Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                                        MouseArea {
                                            id: taskMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                panel.calendarKeyNav = false;
                                                panel.listFocus = taskRow.index;
                                                panel.toggleTask(taskRow.modelData.uid, !taskRow.modelData.done);
                                            }
                                        }
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: parent.radius
                                            visible: taskMouse.pressed
                                            color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
                                        }
                                        Rectangle {
                                            visible: taskRow.focused
                                            x: 0
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 2
                                            height: Math.max(12, parent.height - 24)
                                            radius: 1
                                            color: theme.accent
                                        }

                                        // Flat checkbox (entry `checkbox`): 16px, radius 4, no border.
                                        Rectangle {
                                            x: 8
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: 16
                                            height: 16
                                            radius: 4
                                            color: taskRow.modelData.done ? theme.softAccent : theme.softIconWell
                                            UiIcon {
                                                visible: taskRow.modelData.done
                                                anchors.centerIn: parent
                                                theme: cal.theme
                                                name: "check"
                                                size: 10
                                                color: theme.accent
                                            }
                                        }
                                        Column {
                                            x: 36
                                            anchors.verticalCenter: parent.verticalCenter
                                            width: parent.width - 36 - 34
                                            Text {
                                                width: parent.width
                                                text: taskRow.modelData.title
                                                color: taskRow.modelData.done ? theme.fgMuted : theme.fg
                                                font.family: theme.uiFontFamily
                                                font.pixelSize: 12
                                                font.strikeout: taskRow.modelData.done
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                visible: taskRow.modelData.due !== ""
                                                text: "Due " + NotchDates.shortDate(taskRow.modelData.due)
                                                color: taskRow.modelData.due < panel.todayKey && !taskRow.modelData.done ? theme.danger : theme.fgMuted
                                                font.family: theme.uiFontFamily
                                                font.pixelSize: NotchMetrics.fontCaption
                                            }
                                        }
                                        NotchIconButton {
                                            id: taskTrashBtn
                                            visible: taskRow.focused || taskRow.rowHovered
                                            anchors.right: parent.right
                                            anchors.rightMargin: 4
                                            anchors.verticalCenter: parent.verticalCenter
                                            theme: cal.theme
                                            icon: "delete"
                                            label: "Delete task"
                                            tone: "danger"
                                            size: 26
                                            onClicked: {
                                                panel.deleteEvent(taskRow.modelData.uid);
                                                panel.requestTasks();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
