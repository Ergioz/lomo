// Screen time sub-view of the Wellbeing tab, two segments:
//   - Day: today's hourly bars against yesterday as banded bars (amber = more
//     screen time in that hour, green = less), focus sessions as accent
//     underlines, top apps with their change since yesterday. Clicking an hour
//     filters the apps to it.
//   - Week: the chosen week against the current week (always), moved with the
//     arrows or the 8-week strip, with the top apps of that week.
// Data is the daemon's hour buckets (`wb.buckets`), grouped here by local day.
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var panel
    readonly property var theme: panel.theme
    readonly property var wb: panel.wellbeing

    readonly property bool shown: panel.tabIndex === panel.tabWellbeing && panel.view === "screentime"
    readonly property int maxBody: 372
    readonly property real contentHeight: panel.screenSeg === 0 ? dayColumn.implicitHeight : weekColumn.implicitHeight

    Binding {
        target: panel
        property: "wbBodyHeight"
        value: Math.min(view.maxBody, panel.segmentHeight + 8 + view.contentHeight)
        when: view.shown
    }

    // Screen time: more is bad (warning), less is good (success).
    readonly property color moreColor: theme.warning
    readonly property color lessColor: theme.success

    // ---- Day ----
    property int selectedHour: -1
    readonly property var dayHours: wb.usageToday.hours.map(s => s / 60)
    // Hours after the current one have nothing to compare yet.
    readonly property var yesterdayHours: wb.usageYesterday.hours.map((s, i) => i > wb.nowHour ? wb.usageToday.hours[i] / 60 : s / 60)
    readonly property var focusBands: wb.todaySessions.map(s => [(s.start - wb.today0) / 3600, (s.end - wb.today0) / 3600])
    readonly property var shownApps: selectedHour >= 0
        ? NotchWellbeing.hourApps(wb.buckets, wb.today0, selectedHour)
        : wb.usageToday.apps
    readonly property real shownTotal: {
        let t = 0;
        for (const id in shownApps) t += shownApps[id];
        return t;
    }
    readonly property var dayApps: NotchWellbeing.topApps(shownApps, 4)
    readonly property var yesterdaySoFar: NotchWellbeing.dayUsage(wb.buckets, wb.yesterday0, wb.nowHour).apps

    function appDelta(id) {
        if (selectedHour >= 0 || id === "") return 0;
        return (wb.usageToday.apps[id] || 0) - (yesterdaySoFar[id] || 0);
    }

    // ---- Week ----
    // 0 = this week, -1 = last week, ... down to -7.
    readonly property int weekShift: panel.screenWeekShift
    readonly property real monday: NotchWellbeing.weekStart(wb.nowSecs, weekShift)
    readonly property real thisMonday: NotchWellbeing.weekStart(wb.nowSecs, 0)
    readonly property int todayIndex: Math.round((wb.today0 - thisMonday) / NotchWellbeing.day)
    readonly property var chosen: NotchWellbeing.weekUsage(wb.buckets, monday)
    readonly property var current: NotchWellbeing.weekUsage(wb.buckets, thisMonday)
    readonly property var chosenHours: chosen.days.map(s => s / 3600)
    // Days of this week that have not happened yet cannot be compared.
    readonly property var currentHours: current.days.map((s, i) => i > todayIndex ? chosen.days[i] / 3600 : s / 3600)
    readonly property real chosenSoFar: sumTo(chosen.days, weekShift === 0 ? 6 : todayIndex)
    readonly property real currentSoFar: sumTo(current.days, todayIndex)
    readonly property var weekTotals: {
        const out = [];
        for (let i = -7; i <= 0; i++) out.push(NotchWellbeing.weekUsage(wb.buckets, NotchWellbeing.weekStart(wb.nowSecs, i)).total);
        return out;
    }
    readonly property real weekMax: Math.max(1, ...weekTotals)

    function sumTo(days, last) {
        let t = 0;
        for (let i = 0; i <= last && i < days.length; i++) t += days[i];
        return t;
    }

    function weekLabel() {
        const a = new Date(monday * 1000);
        const b = new Date((monday + 6 * NotchWellbeing.day) * 1000);
        const mon = d => Qt.locale("en_US").monthName(d.getMonth(), Locale.ShortFormat);
        const range = a.getMonth() === b.getMonth()
            ? mon(a) + " " + a.getDate() + "-" + b.getDate()
            : mon(a) + " " + a.getDate() + " - " + mon(b) + " " + b.getDate();
        return range;
    }

    component AppRow: Item {
        id: appRow
        property string appId: ""
        property real secs: 0
        property real share: 0
        property real delta: 0
        width: parent ? parent.width : 300
        height: 28
        Rectangle {
            id: well
            anchors.verticalCenter: parent.verticalCenter
            width: 22 // audit-ok: decorative app glyph, not a control, so no tooltip
            height: 22
            radius: 6
            color: view.theme.softIconWell
            UiIcon { anchors.centerIn: parent; theme: view.theme; name: appRow.appId === "" ? "menu" : NotchWellbeing.appGlyph(appRow.appId); size: 16; color: view.theme.fgMuted }
        }
        Text {
            id: nm
            x: 30
            anchors.verticalCenter: parent.verticalCenter
            width: 66
            text: NotchWellbeing.appName(appRow.appId)
            elide: Text.ElideRight
            color: view.theme.fg
            font.family: view.theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontBody
        }
        UiProgressBar {
            x: 102
            anchors.verticalCenter: parent.verticalCenter
            theme: view.theme
            width: parent.width - 102 - 96
            percent: appRow.share * 100
            semantic: false
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 44
            anchors.verticalCenter: parent.verticalCenter
            width: 48
            horizontalAlignment: Text.AlignRight
            text: NotchWellbeing.span(appRow.secs)
            color: view.theme.fg
            font.family: view.theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontCaption
        }
        Text {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 40
            horizontalAlignment: Text.AlignRight
            visible: Math.abs(appRow.delta) >= 60
            text: (appRow.delta > 0 ? "▲ " : "▼ ") + NotchWellbeing.span(Math.abs(appRow.delta))
            color: appRow.delta > 0 ? view.moreColor : view.lessColor
            font.family: view.theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontMicro
        }
    }

    Column {
        anchors.fill: parent
        spacing: 8

        NotchSegmentedControl {
            width: parent.width
            theme: view.theme
            tabs: ["Day", "Week"]
            currentIndex: panel.screenSeg
            onTabSelected: i => panel.screenSeg = i
        }

        Flickable {
            width: parent.width
            height: parent.height - panel.segmentHeight - 8
            contentHeight: view.contentHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            // ---------------- Day ----------------
            Column {
                id: dayColumn
                visible: panel.screenSeg === 0
                width: parent.width
                spacing: 8

                Rectangle {
                    width: parent.width
                    radius: 12
                    color: view.theme.softCard
                    height: dayInner.implicitHeight + 24
                    Column {
                        id: dayInner
                        x: 12
                        y: 12
                        width: parent.width - 24
                        spacing: 8

                        Row {
                            spacing: 8
                            Text {
                                text: NotchWellbeing.span(view.shownTotal)
                                color: view.theme.fg
                                font.family: view.theme.uiFontFamily
                                font.pixelSize: 18
                                font.weight: Font.DemiBold
                            }
                            Text {
                                anchors.bottom: parent.bottom
                                text: view.selectedHour >= 0
                                    ? "of " + NotchDates.hhmm(view.selectedHour * 60) + "-" + NotchDates.hhmm((view.selectedHour + 1) * 60) + " · click again to clear"
                                    : (Math.abs(wb.deltaVsYesterday) < 60 ? "same as yesterday so far"
                                        : (wb.deltaVsYesterday > 0 ? "▲ " : "▼ ") + NotchWellbeing.span(Math.abs(wb.deltaVsYesterday)) + " vs yesterday so far")
                                color: view.selectedHour >= 0 || Math.abs(wb.deltaVsYesterday) < 60 ? view.theme.fgMuted
                                    : (wb.deltaVsYesterday > 0 ? view.moreColor : view.lessColor)
                                font.family: view.theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                            }
                        }

                        NotchBandChart {
                            width: parent.width
                            theme: view.theme
                            cur: view.dayHours
                            prev: view.yesterdayHours
                            chartHeight: 56
                            labels: ["00", "06", "12", "18"]
                            selected: view.selectedHour
                            focusBands: view.focusBands
                            moreColor: view.moreColor
                            lessColor: view.lessColor
                            showLegend: true
                            legendNote: "vs yesterday · focus underlined"
                            onSlotClicked: i => view.selectedHour = view.selectedHour === i ? -1 : i
                        }

                        Column {
                            width: parent.width
                            Item {
                                visible: view.dayApps.length === 0
                                width: parent.width
                                height: 40
                                Text {
                                    anchors.centerIn: parent
                                    text: wb.screenLoaded ? "No screen time recorded yet" : "Loading…"
                                    color: view.theme.fgMuted
                                    font.family: view.theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                }
                            }
                            Repeater {
                                model: view.dayApps
                                AppRow {
                                    required property var modelData
                                    appId: modelData.id
                                    secs: modelData.secs
                                    share: view.dayApps.length > 0 ? modelData.secs / view.dayApps[0].secs : 0
                                    delta: view.appDelta(modelData.id)
                                }
                            }
                        }
                    }
                }
            }

            // ---------------- Week ----------------
            Column {
                id: weekColumn
                visible: panel.screenSeg === 1
                width: parent.width
                spacing: 8

                Rectangle {
                    width: parent.width
                    radius: 12
                    color: view.theme.softCard
                    height: weekInner.implicitHeight + 24
                    Column {
                        id: weekInner
                        x: 12
                        y: 12
                        width: parent.width - 24
                        spacing: 8

                        Row {
                            width: parent.width
                            spacing: 8
                            UiIconButton {
                                theme: view.theme
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "chevron_left"
                                label: "Previous week"
                                enabled: panel.screenWeekShift > -7
                                onClicked: panel.screenWeekShift -= 1
                            }
                            Column {
                                width: parent.width - 2 * 26 - 16
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: NotchWellbeing.span(view.chosen.total)
                                    color: view.theme.fg
                                    font.family: view.theme.uiFontFamily
                                    font.pixelSize: 18
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    readonly property real d: view.weekShift === 0 ? 0 : view.chosenSoFar - view.currentSoFar
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: view.weekShift === 0 ? "This week · " + view.weekLabel()
                                        : (Math.abs(d) < 60 ? "same as this week so far" : (d > 0 ? "▲ " : "▼ ") + NotchWellbeing.span(Math.abs(d)) + " vs this week so far")
                                    color: view.weekShift === 0 || Math.abs(d) < 60 ? view.theme.fgMuted : (d > 0 ? view.moreColor : view.lessColor)
                                    font.family: view.theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontCaption
                                }
                            }
                            UiIconButton {
                                theme: view.theme
                                anchors.verticalCenter: parent.verticalCenter
                                icon: "chevron_right"
                                label: "Next week"
                                enabled: panel.screenWeekShift < 0
                                onClicked: panel.screenWeekShift += 1
                            }
                        }

                        NotchBandChart {
                            width: parent.width
                            theme: view.theme
                            cur: view.chosenHours
                            prev: view.currentHours
                            compare: view.weekShift !== 0
                            chartHeight: 64
                            gap: 8
                            labels: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                            moreColor: view.moreColor
                            lessColor: view.lessColor
                            showLegend: view.weekShift !== 0
                            legendNote: "vs this week"
                        }

                        Row {
                            width: parent.width
                            UiSectionLabel {
                                width: parent.width / 2
                                theme: view.theme
                                text: view.weekShift === 0 ? "Last 8 weeks" : "Week of " + Qt.formatDate(new Date(view.monday * 1000), "d MMM")
                            }
                            Text {
                                width: parent.width / 2
                                horizontalAlignment: Text.AlignRight
                                text: view.weekShift === 0 ? "" : view.weekLabel()
                                color: view.theme.fgMuted
                                font.family: view.theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontMicro
                            }
                        }

                        Row {
                            width: parent.width
                            height: 40
                            spacing: 6
                            Repeater {
                                model: view.weekTotals
                                Item {
                                    required property real modelData
                                    required property int index
                                    width: (parent.width - 7 * 6) / 8
                                    height: 40
                                    Rectangle {
                                        anchors.bottom: parent.bottom
                                        width: parent.width
                                        height: Math.max(3, parent.modelData / view.weekMax * 40)
                                        radius: 3
                                        // The chosen week is solid accent, this week (when not chosen) a half accent, the rest a track that lifts to the hover tone.
                                        color: parent.index - 7 === view.weekShift ? view.theme.accent
                                            : parent.index === 7 ? Qt.rgba(view.theme.accent.r, view.theme.accent.g, view.theme.accent.b, 0.5)
                                            : weekHit.containsMouse ? view.theme.softHover : view.theme.softTrack
                                    }
                                    MouseArea {
                                        id: weekHit
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: panel.screenWeekShift = parent.index - 7
                                    }
                                }
                            }
                        }

                        Column {
                            width: parent.width
                            Repeater {
                                model: NotchWellbeing.topApps(view.chosen.apps, 4)
                                AppRow {
                                    required property var modelData
                                    appId: modelData.id
                                    secs: modelData.secs
                                    share: view.chosen.total > 0 ? modelData.secs / NotchWellbeing.topApps(view.chosen.apps, 4)[0].secs : 0
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
