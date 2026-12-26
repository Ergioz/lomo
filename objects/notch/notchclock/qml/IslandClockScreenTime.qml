// Screen time sub-view of the Wellbeing tab, two segments:
//   - Day: today's hourly bars against yesterday as banded bars (entry
//     `band-chart`), today's focus in words, top apps with their change since
//     yesterday. A click, or Left and Right, chooses an hour and filters the
//     apps to it; Esc clears it.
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
    // Sizes come from data, never from `implicitHeight` (CODING_STANDARDS). The parts of a group are 8 apart, groups 12 (entry `surfaces`);
    // an app row is 28. Day: total (23), chart with labels and legend (92), the focus line (13)
    // when there is one, the apps or the 40 high empty text.
    readonly property int dayHeight: 23 + 8 + 92 + (selectedHour < 0 && focusLine !== "" ? 8 + 13 : 0)
        + 12 + (dayApps.length === 0 ? 40 : 28 * dayApps.length)
    // Week: the week switch (36), the chart (100, or 80 without the legend of this week), the
    // label (14), the eight weeks (48) and the apps, if any.
    readonly property int weekAppCount: NotchWellbeing.topApps(chosen.apps, 4).length
    readonly property int weekHeight: 36 + 8 + (weekShift !== 0 ? 100 : 80) + 12 + 14 + 8 + 48
        + (weekAppCount > 0 ? 12 + 28 * weekAppCount : 0)
    readonly property int contentHeight: panel.screenSeg === 0 ? dayHeight : weekHeight

    Binding {
        target: panel
        property: "wbBodyHeight"
        value: Math.min(view.maxBody, panel.segmentHeight + 8 + 2 * panel.sectionPad + view.contentHeight)
        when: view.shown
    }

    // A delta follows the band chart: accent when up, muted when down.
    function deltaColor(d) {
        return d > 0 ? theme.accent : theme.fgMuted;
    }

    // ---- Day ----
    // Owned by the panel, which handles the keys.
    readonly property int selectedHour: panel.screenHour
    readonly property var dayHours: wb.usageToday.hours.map(s => s / 60)
    // Hours after the current one have nothing to compare yet.
    readonly property var yesterdayHours: wb.usageYesterday.hours.map((s, i) => i > wb.nowHour ? wb.usageToday.hours[i] / 60 : s / 60)
    // Today's focus in words: the times up to two sessions, then their number.
    readonly property string focusLine: {
        const all = wb.todaySessions;
        if (all.length === 0) return "";
        const at = secs => NotchDates.hhmm(Math.floor((secs - wb.today0) / 60));
        const sorted = all.slice().sort((a, b) => a.start - b.start);
        return "Focus " + NotchWellbeing.span(wb.todayFocusSecs) + " · "
            + (all.length > 2 ? all.length + " sessions" : sorted.map(s => at(s.start) + "-" + at(s.end)).join(", "));
    }
    // Seconds of focus inside the chosen hour.
    readonly property real hourFocus: {
        if (selectedHour < 0) return 0;
        const from = wb.today0 + selectedHour * 3600;
        let t = 0;
        for (const s of wb.todaySessions) t += Math.max(0, Math.min(s.end, from + 3600) - Math.max(s.start, from));
        return t;
    }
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
            color: view.deltaColor(appRow.delta)
            font.family: view.theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontMicro
        }
    }

    Column {
        anchors.fill: parent
        spacing: 8

        UiSegmented {
            width: parent.width
            theme: view.theme
            items: ["Day", "Week"]
            currentIndex: panel.screenSeg
            onItemSelected: i => panel.screenSeg = i
        }

        // The one section under the Day / Week switch (entry `surfaces`).
        UiSection {
            width: parent.width
            height: parent.height - panel.segmentHeight - 8
            theme: view.theme

        Flickable {
            x: panel.sectionPad
            y: panel.sectionPad
            width: parent.width - 2 * panel.sectionPad
            height: parent.height - 2 * panel.sectionPad
            contentHeight: view.contentHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            // ---------------- Day ----------------
            Column {
                id: dayColumn
                visible: panel.screenSeg === 0
                width: parent.width
                spacing: 6

                Item {
                    width: parent.width
                    height: dayInner.implicitHeight
                    Column {
                        id: dayInner
                        width: parent.width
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
                                    ? "of " + NotchDates.hhmm(view.selectedHour * 60) + "-" + NotchDates.hhmm((view.selectedHour + 1) * 60)
                                        + (view.hourFocus > 0 ? " · " + NotchWellbeing.span(view.hourFocus) + " of focus" : "")
                                    : (Math.abs(wb.deltaVsYesterday) < 60 ? "same as yesterday so far"
                                        : (wb.deltaVsYesterday > 0 ? "▲ " : "▼ ") + NotchWellbeing.span(Math.abs(wb.deltaVsYesterday)) + " vs yesterday so far")
                                color: view.selectedHour >= 0 || Math.abs(wb.deltaVsYesterday) < 60 ? view.theme.fgMuted : view.deltaColor(wb.deltaVsYesterday)
                                font.family: view.theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                            }
                        }

                        UiBandChart {
                            width: parent.width
                            theme: view.theme
                            cur: view.dayHours
                            prev: view.yesterdayHours
                            chartHeight: 56
                            labels: ["00", "06", "12", "18"]
                            selected: view.selectedHour
                            showLegend: true
                            versus: "yesterday"
                            onSlotClicked: i => panel.screenHour = view.selectedHour === i ? -1 : i
                        }

                        Text {
                            width: parent.width
                            visible: view.selectedHour < 0 && view.focusLine !== ""
                            text: view.focusLine
                            elide: Text.ElideRight
                            color: view.theme.fgMuted
                            font.family: view.theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                        }

                        Column {
                            width: parent.width
                            topPadding: 4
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
                spacing: 6

                Item {
                    width: parent.width
                    height: weekInner.implicitHeight
                    Column {
                        id: weekInner
                        width: parent.width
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
                                    color: view.weekShift === 0 || Math.abs(d) < 60 ? view.theme.fgMuted : view.deltaColor(d)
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

                        UiBandChart {
                            width: parent.width
                            theme: view.theme
                            cur: view.chosenHours
                            prev: view.currentHours
                            compare: view.weekShift !== 0
                            chartHeight: 64
                            labels: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                            showLegend: view.weekShift !== 0
                            versus: "this week"
                        }

                        Row {
                            width: parent.width
                            topPadding: 4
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

                        UiWeekStrip {
                            width: parent.width
                            theme: view.theme
                            values: view.weekTotals
                            chosen: 7 + view.weekShift
                            onPicked: index => panel.screenWeekShift = index - 7
                        }

                        Column {
                            width: parent.width
                            topPadding: view.weekAppCount > 0 ? 4 : 0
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
}
