// Today page of the clock panel: weather hero on top, full month below with an
// attached footer. The hero opens Weather, the footer arrow opens Calendar.
// States of the hero: loading, no place yet (empty state with an action),
// forecast (glyph, temperature, place chip, the place's clock) and unavailable.
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: today

    required property var panel
    readonly property var theme: panel.theme
    readonly property var cur: panel.forecast ? panel.forecast.current : null
    readonly property var day0: panel.forecast && panel.forecast.daily.length > 0 ? panel.forecast.daily[0] : null

    // A real pointer move (over 2px, not the jitter of a panel sliding under it) hides the keyboard focus.
    HoverHandler {
        property point last: Qt.point(-1, -1)
        onPointChanged: {
            const p = point.scenePosition;
            if (last.x >= 0 && Math.abs(p.x - last.x) + Math.abs(p.y - last.y) > 2) today.panel.todayKeyNav = false;
            last = p;
        }
        onHoveredChanged: if (!hovered) last = Qt.point(-1, -1)
    }

    // Footer wording: the selected day's summary when it is not today,
    // otherwise what is next.
    readonly property bool showsOtherDay: panel.selectedDay !== "" && panel.selectedDay !== panel.todayKey
    readonly property string footerMain: {
        if (showsOtherDay) {
            const n = panel.dayEvents.length;
            return NotchDates.shortDate(panel.selectedDay) + " · " + (n === 0 ? "free" : n + (n === 1 ? " event" : " events"));
        }
        const next = panel.nextEvent;
        if (!next) return "Nothing planned";
        const ev = next.event;
        return (next.minutes >= 0 ? NotchDates.hhmm(next.minutes) + "  " : "") + ev.title;
    }
    readonly property string footerSub: {
        if (showsOtherDay) {
            const first = panel.dayEvents.length > 0 ? panel.dayEvents[0] : null;
            return first && !first.allDay ? "from " + NotchDates.hhmm(first.startMin) : "";
        }
        const next = panel.nextEvent;
        return next ? panel.relativeIn(next.inMinutes) : "";
    }

    // Material Symbols name for the panel's weather glyph key.
    function weatherIcon(key) {
        const m = {
            "sun": "sunny",
            "moon": "bedtime",
            "partly": "partly_cloudy_day",
            "cloud": "cloud",
            "fog": "foggy",
            "rain": "rainy",
            "snow": "weather_snowy",
            "thunder": "thunderstorm"
        };
        return m[key] || "cloud";
    }

    Column {
        anchors.fill: parent
        spacing: 8

        // --- Weather hero ---
        // A clickable section: `sectionCurrent` while it is the current block (entry `surfaces`).
        Rectangle {
            id: hero
            readonly property bool uiSection: true
            width: parent.width
            height: panel.heroHeight
            radius: 6
            color: ((panel.todayKeyNav && panel.todayFocus === 0) || heroMouse.containsMouse) ? theme.sectionCurrent : theme.sectionFill
            scale: heroMouse.pressed ? 0.98 : 1.0
            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
            Rectangle {
                anchors.fill: parent
                radius: 6
                visible: heroMouse.pressed
                color: Qt.rgba(theme.fg.r, theme.fg.g, theme.fg.b, 0.10)
            }
            Rectangle {
                visible: panel.todayKeyNav && panel.todayFocus === 0
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: Math.max(12, parent.height - 24)
                radius: 1
                color: theme.accent
            }

            MouseArea {
                id: heroMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    panel.todayFocus = 0;
                    if (panel.places.length === 0) panel.pushView("places");
                    else panel.pushView("weather");
                }
            }

            // Forecast
            Item {
                anchors.fill: parent
                visible: today.cur !== null

                Row {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    UiIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        theme: today.theme
                        name: today.weatherIcon(today.cur ? panel.glyphFor(today.cur.icon, today.cur.isDay) : "cloud")
                        color: theme.accent
                        size: 20
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: today.cur ? panel.degrees(today.cur.temp) : ""
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: 34
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: today.cur
                                ? today.cur.condition + (today.day0 ? " · H " + panel.degrees(today.day0.max) + " · L " + panel.degrees(today.day0.min) : "")
                                : ""
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontCaption
                        }
                    }
                }

                Column {
                    anchors.right: parent.right
                    anchors.rightMargin: 32
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4
                    UiButton {
                        anchors.right: parent.right
                        theme: today.theme
                        icon: "public"
                        text: panel.placeName
                        onClicked: panel.pushView("places")
                    }
                    Text {
                        anchors.right: parent.right
                        text: panel.clockText
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 18
                        font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.right: parent.right
                        text: panel.deltaText
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                    }
                }

                UiIcon {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    theme: today.theme
                    name: "chevron_right"
                    color: (heroMouse.containsMouse || (panel.todayKeyNav && panel.todayFocus === 0)) ? theme.fg : theme.fgMuted
                    size: 16
                }
            }

            // Empty state: no place saved yet.
            Row {
                anchors.centerIn: parent
                visible: panel.placesLoaded && panel.places.length === 0
                spacing: 12
                UiIcon { anchors.verticalCenter: parent.verticalCenter; theme: today.theme; name: "public"; color: theme.accent; size: 20 }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: "No place yet"
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "Add a city for weather and its clock"
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                    }
                }
                NotchIconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    theme: today.theme
                    icon: "plus"
                    label: "Add a place"
                    tone: "accent"
                    emphasis: true
                    onClicked: panel.pushView("places")
                }
            }

            // Place saved but no forecast: loading, or unavailable.
            Row {
                anchors.centerIn: parent
                visible: panel.places.length > 0 && today.cur === null
                spacing: 12
                UiIcon { anchors.verticalCenter: parent.verticalCenter; theme: today.theme; name: "cloud"; color: theme.fgMuted; size: 20 }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Text {
                        text: panel.weatherLoading ? "Loading forecast…" : "Weather unavailable"
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: panel.weatherBody && panel.weatherBody.error ? panel.weatherBody.error : panel.placeName
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        elide: Text.ElideRight
                        width: 180
                    }
                }
                NotchIconButton {
                    anchors.verticalCenter: parent.verticalCenter
                    theme: today.theme
                    icon: "refresh"
                    label: "Retry"
                    onClicked: panel.requestWeather(true)
                }
            }
        }

        // --- Month card with attached footer ---
        Rectangle {
            id: monthCard
            readonly property bool uiSection: true
            width: parent.width
            height: panel.monthCardHeight
            radius: 6
            color: panel.todayKeyNav && panel.todayFocus === 1 ? theme.sectionCurrent : theme.sectionFill
            Rectangle {
                visible: panel.todayKeyNav && panel.todayFocus === 1
                x: 0
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: Math.max(12, parent.height - 24)
                radius: 1
                color: theme.accent
            }

            NotchMonthGrid {
                x: 12
                y: 10
                width: parent.width - 24
                theme: today.theme
                year: panel.viewYear
                month: panel.viewMonth
                todayKey: panel.todayKey
                selectedKey: panel.selectedDay
                focusedKey: panel.todayKeyNav && panel.todayFocus === 1 ? panel.activeDay : ""
                marks: panel.dayMarks
                holidays: panel.holidayMap
                titleHint: "Week " + NotchDates.isoWeek(panel.activeDay)
                onDaySelected: key => {
                    panel.todayFocus = 1;
                    panel.selectDay(key);
                }
                onMonthStep: delta => panel.stepMonth(delta)
            }

            // Footer: arrow on the left opens Calendar, plus adds an event.
            Item {
                x: 12
                y: parent.height - panel.monthFooterHeight
                width: parent.width - 24
                height: panel.monthFooterHeight

                Rectangle {
                    width: parent.width
                    height: 1
                    color: theme.softTrack
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: panel.pushView("calendar")
                }

                NotchIconButton {
                    id: openCalendar
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 1
                    theme: today.theme
                    icon: "chevron_right"
                    label: "Open calendar"
                    tone: "accent"
                    size: 30
                    onClicked: panel.pushView("calendar")
                }

                Row {
                    anchors.left: openCalendar.right
                    anchors.leftMargin: 8
                    anchors.right: addEvent.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 1
                    spacing: 8
                    clip: true
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: today.footerMain
                        color: theme.fg
                        font.family: theme.uiFontFamily
                        font.pixelSize: 12
                        elide: Text.ElideRight
                        width: Math.min(implicitWidth, parent.width - subText.implicitWidth - 8)
                    }
                    Text {
                        id: subText
                        anchors.verticalCenter: parent.verticalCenter
                        text: today.footerSub
                        color: theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                    }
                }

                NotchIconButton {
                    id: addEvent
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: 1
                    theme: today.theme
                    icon: "plus"
                    label: "Add event"
                    size: 26
                    onClicked: {
                        if (panel.selectedDay === "") panel.selectedDay = panel.todayKey;
                        panel.pushView("event");
                    }
                }
            }
        }
    }
}
