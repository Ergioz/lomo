// Focus sub-view of the Wellbeing tab, two segments:
//   - History: focus time today / this week, average session, completion
//     rate, a 7-day chart against the previous week, and the sessions grouped
//     by day with the names given when they were started.
//   - Rules: `IslandClockFocusRules.qml`.
// Focus time is the time the timer ran (idle pauses are not counted).
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: view

    required property var panel
    readonly property var theme: panel.theme
    readonly property var wb: panel.wellbeing

    readonly property bool shown: panel.tabIndex === panel.tabWellbeing && panel.view === "focus"
    readonly property real nowSecs: Math.floor(panel.nowMs / 1000)
    readonly property int maxBody: 372
    // Sizes come from data, never from `implicitHeight` (CODING_STANDARDS). History: the four
    // numbers (30), 8, the chart with its labels and legend (76), 12, then the days.
    readonly property int historyHeight: 30 + 8 + 76 + 12 + sessionsHeight
    // A day is its label (18, plus 6 above from the second on) and 30 per session, days 3 apart.
    readonly property int sessionsHeight: groups.length === 0 ? 70
        : groups.reduce((sum, g, i) => sum + (i > 0 ? 24 : 18) + 30 * g.sessions.length, 0) + 3 * (groups.length - 1)
    readonly property int contentHeight: panel.focusSeg === 0 ? historyHeight : rulesView.dataHeight

    Binding {
        target: panel
        property: "wbBodyHeight"
        value: Math.min(view.maxBody, panel.folderHeight + 2 * panel.sectionPad + view.contentHeight)
        when: view.shown
    }

    // ---- History data ----
    readonly property real today0: NotchWellbeing.dayStart(nowSecs, 0)
    readonly property real monday: NotchWellbeing.weekStart(nowSecs, 0)
    readonly property var thisWeek: NotchWellbeing.weekFocus(wb.history, monday)
    readonly property var lastWeek: NotchWellbeing.weekFocus(wb.history, NotchWellbeing.weekStart(nowSecs, -1))
    readonly property int todayIndex: Math.round((today0 - monday) / NotchWellbeing.day)
    // Future days of this week have nothing to compare yet.
    readonly property var weekCur: thisWeek.map(s => s / 60)
    readonly property var weekPrev: lastWeek.map((s, i) => i > todayIndex ? thisWeek[i] / 60 : s / 60)
    readonly property real todaySecs: NotchWellbeing.sumLength(NotchWellbeing.between(wb.history, today0, today0 + NotchWellbeing.day))
    readonly property real weekSecs: NotchWellbeing.sumLength(NotchWellbeing.between(wb.history, monday, monday + 7 * NotchWellbeing.day))
    readonly property var recent: NotchWellbeing.between(wb.history, nowSecs - 30 * NotchWellbeing.day, nowSecs + 3600)
    readonly property real avgSecs: recent.length > 0 ? NotchWellbeing.sumLength(recent) / recent.length : 0
    readonly property int completedPct: {
        if (recent.length === 0) return 0;
        let done = 0;
        for (let i = 0; i < recent.length; i++) if (recent[i].completed) done++;
        return Math.round(100 * done / recent.length);
    }
    readonly property var groups: NotchWellbeing.groupByDay(wb.history, nowSecs, 7)

    component Stat: Column {
        property string value: ""
        property string label: ""
        Text { text: parent.value; color: view.theme.fg; font.family: view.theme.uiFontFamily; font.pixelSize: 14; font.weight: Font.DemiBold }
        Text { text: parent.label; color: view.theme.fgMuted; font.family: view.theme.uiFontFamily; font.pixelSize: NotchMetrics.fontMicro }
    }

    Column {
        anchors.fill: parent
        spacing: 0

        UiTabStrip {
            folder: true
            width: parent.width
            theme: view.theme
            tabs: ["History", "Rules"]
            currentIndex: panel.focusSeg
            onTabSelected: i => panel.focusSeg = i
        }

        // The one section under the folder tabs (entry `surfaces`); the groups inside are told apart by space.
        UiSection {
            width: parent.width
            height: parent.height - panel.folderHeight
            theme: view.theme
            // The first tab runs into the section.
            squareStart: panel.focusSeg === 0

        Flickable {
            x: panel.sectionPad
            y: panel.sectionPad
            width: parent.width - 2 * panel.sectionPad
            height: parent.height - 2 * panel.sectionPad
            contentHeight: view.contentHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: histColumn
                visible: panel.focusSeg === 0
                width: parent.width
                spacing: 12

                Item {
                    width: parent.width
                    height: statsColumn.implicitHeight
                    Column {
                        id: statsColumn
                        width: parent.width
                        spacing: 8
                        Row {
                            width: parent.width
                            Stat { width: parent.width / 4; value: NotchWellbeing.span(view.todaySecs); label: "today" }
                            Stat { width: parent.width / 4; value: NotchWellbeing.span(view.weekSecs); label: "this week" }
                            Stat { width: parent.width / 4; value: NotchWellbeing.span(view.avgSecs); label: "avg session" }
                            Stat { width: parent.width / 4; value: view.recent.length > 0 ? view.completedPct + "%" : "-"; label: "completed" }
                        }
                        UiBandChart {
                            width: parent.width
                            theme: view.theme
                            cur: view.weekCur
                            prev: view.weekPrev
                            chartHeight: 40
                            labels: ["M", "T", "W", "T", "F", "S", "S"]
                            showLegend: true
                            versus: "last week"
                        }
                    }
                }

                Item {
                    width: parent.width
                    height: listColumn.implicitHeight
                    Column {
                        id: listColumn
                        width: parent.width
                        spacing: 3

                        Item {
                            visible: view.groups.length === 0
                            width: parent.width
                            height: 70
                            Column {
                                anchors.centerIn: parent
                                spacing: 6
                                UiIcon { anchors.horizontalCenter: parent.horizontalCenter; theme: view.theme; name: "bolt"; size: 20; color: view.theme.fgMuted }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "No focus sessions yet"; color: view.theme.fg; font.family: view.theme.uiFontFamily; font.pixelSize: 12 }
                            }
                        }

                        Repeater {
                            model: view.groups
                            Column {
                                required property var modelData
                                required property int index
                                width: listColumn.width
                                UiSectionLabel { theme: view.theme; text: parent.modelData.label; topPadding: parent.index > 0 ? 6 : 0; bottomPadding: 4 }
                                Repeater {
                                    model: parent.modelData.sessions
                                    UiListRow {
                                        required property var modelData
                                        theme: view.theme
                                        currentFill: view.theme.sectionCurrent
                                        clickable: false
                                        icon: modelData.completed ? "check" : "close"
                                        title: modelData.name
                                        Text {
                                            text: NotchWellbeing.sessionRange(modelData)
                                            color: view.theme.fgMuted
                                            font.family: view.theme.uiFontFamily
                                            font.pixelSize: NotchMetrics.fontMicro
                                        }
                                        Text {
                                            text: NotchWellbeing.span(NotchWellbeing.lengthOf(modelData))
                                            color: modelData.completed ? view.theme.fg : view.theme.fgMuted
                                            font.family: view.theme.uiFontFamily
                                            font.pixelSize: NotchMetrics.fontBody
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            IslandClockFocusRules {
                id: rulesView
                visible: panel.focusSeg === 1
                width: parent.width
                panel: view.panel
            }
        }
        }
    }
}
