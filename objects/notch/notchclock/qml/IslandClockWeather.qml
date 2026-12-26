// Weather sub-view of the clock panel: segmented Now · Hourly · 7 days, and a
// globe button that opens Places. The 24h chart is scrubbable (hover or drag,
// or Left/Right): the readout and the metric tiles follow the cursor, all from
// the one forecast the daemon already fetched, so scrubbing never waits on
// the network.
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: weather

    required property var panel
    readonly property var theme: panel.theme
    readonly property var fc: panel.forecast
    readonly property var hourly: fc ? fc.hourly : null
    readonly property int count: panel.scrubCount
    readonly property int idx: Math.min(count - 1, panel.scrubIndex)

    // Values of the 24 charted hours for series 0 temp, 1 feels, 2 rain, 3 wind.
    function seriesValues(series) {
        if (!hourly) return [];
        const src = [hourly.temp, hourly.feels, hourly.rain, hourly.wind][series] || [];
        return src.slice(0, count);
    }

    function seriesRange(series, values) {
        if (series === 2) return { min: 0, max: 100 };
        if (values.length === 0) return { min: 0, max: 1 };
        let lo = values[0], hi = values[0];
        for (let i = 1; i < values.length; i++) {
            lo = Math.min(lo, values[i]);
            hi = Math.max(hi, values[i]);
        }
        if (series === 3) return { min: 0, max: Math.max(15, Math.ceil(hi + 2)) };
        return { min: Math.floor(lo) - 1, max: Math.ceil(hi) + 1 };
    }

    function hourLabel(i) {
        if (!hourly) return "";
        const w = NotchDates.placeWall(hourly.t[i] * 1000, panel.offsetSec);
        return NotchDates.pad(w.getUTCHours()) + ":00";
    }

    function whenText(i) {
        if (i === 0) return "Now";
        const w = NotchDates.placeWall(hourly.t[i] * 1000, panel.offsetSec);
        const k = NotchDates.keyOfWall(w);
        return (k === panel.todayKey ? "" : NotchDates.dayShort[NotchDates.weekday(k)] + " ") + hourLabel(i);
    }

    readonly property var axis: {
        const out = [];
        if (!hourly) return out;
        const stops = [0, 6, 12, 18, count - 1];
        for (let i = 0; i < stops.length; i++) out.push({ index: stops[i], text: stops[i] === 0 ? "Now" : hourLabel(stops[i]) });
        return out;
    }

    // Material Symbols name for a weather key from `panel.glyphFor`.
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

    function unit(series) {
        return series === 2 ? "%" : series === 3 ? " km/h" : "°";
    }

    function formatValue(series, v) {
        return Math.round(v) + unit(series);
    }

    function sunText(ts) {
        const w = NotchDates.placeWall(ts * 1000, panel.offsetSec);
        return NotchDates.wallHhmm(w);
    }

    // One line of insight about the next 24 hours of rain.
    readonly property string rainInsight: {
        if (!hourly) return "";
        const rain = hourly.rain.slice(0, count);
        let peak = 0, first = -1, last = -1;
        for (let i = 0; i < rain.length; i++) {
            peak = Math.max(peak, rain[i]);
            if (rain[i] >= 40) {
                if (first < 0) first = i;
                last = i;
            }
        }
        if (peak < 30) return "No rain expected in the next 24 hours";
        if (first < 0) return "Slight chance of rain, peak " + Math.round(peak) + "%";
        return "Rain likely " + hourLabel(first) + " – " + hourLabel(last) + ", peak " + Math.round(peak) + "%";
    }

    // --- Scrub card: readout, optional series pills, chart ---
    component ScrubCard: Rectangle {
        id: card
        property bool large: false
        readonly property int series: large ? panel.hourlySeries : 0
        readonly property var values: weather.seriesValues(series)
        readonly property var range: weather.seriesRange(series, values)

        width: parent ? parent.width : 300
        height: large ? panel.scrubLargeHeight : panel.scrubCompactHeight
        radius: 12
        color: "transparent"

        Row {
            x: 12
            y: 10
            height: 42
            spacing: 8
            UiIcon {
                anchors.verticalCenter: parent.verticalCenter
                theme: weather.theme
                name: weather.weatherIcon(weather.hourly ? panel.glyphFor(weather.hourly.icon[weather.idx], weather.hourly.isDay[weather.idx]) : "cloud")
                color: theme.accent
                size: 20
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    text: card.values.length > weather.idx ? weather.formatValue(card.series, card.values[weather.idx]) : ""
                    color: theme.fg
                    font.family: theme.uiFontFamily
                    font.pixelSize: 24
                    font.weight: Font.DemiBold
                }
                Text {
                    text: weather.hourly ? weather.hourly.condition[weather.idx] : ""
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 12
            y: 12
            spacing: 8
            UiButton {
                visible: weather.idx !== 0
                theme: weather.theme
                icon: "restart_alt"
                text: "Now"
                onClicked: panel.scrubIndex = 0
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: weather.hourly ? weather.whenText(weather.idx) : ""
                color: theme.accent
                font.family: theme.uiFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }

        UiSegmented {
            visible: card.large
            x: 12
            y: 10 + 42 + 6
            width: parent.width - 24
            theme: weather.theme
            items: ["Temp", "Feels", "Rain", "Wind"]
            currentIndex: panel.hourlySeries
            onItemSelected: index => panel.hourlySeries = index
        }

        NotchScrubChart {
            x: 0
            y: card.large ? 10 + 42 + 6 + 30 + 4 : 10 + 42 + 4
            width: parent.width
            theme: weather.theme
            values: card.values
            minValue: card.range.min
            maxValue: card.range.max
            index: weather.idx
            plotHeight: card.large ? 92 : 40
            axisLabels: weather.axis
            halo: weather.theme.sectionFill
            onIndexMoved: i => panel.scrubIndex = i
        }
    }

    component MetricTiles: Rectangle {
        id: tiles
        readonly property var day0: weather.fc && weather.fc.daily.length > 0 ? weather.fc.daily[0] : null
        readonly property var items: !weather.hourly ? [] : [
            { i: "device_thermostat", l: "Feels like", v: panel.degrees(weather.hourly.feels[weather.idx]) },
            { i: "water_drop", l: "Humidity", v: Math.round(weather.hourly.humidity[weather.idx]) + "%" },
            { i: "air", l: "Wind", v: Math.round(weather.hourly.wind[weather.idx]) + " km/h" },
            { i: "rainy", l: "Rain chance", v: Math.round(weather.hourly.rain[weather.idx]) + "%" },
            { i: "sunny", l: "UV index", v: weather.hourly.uv[weather.idx].toFixed(1) },
            { i: "wb_twilight", l: "Sunrise · sunset", v: day0 ? weather.sunText(day0.sunrise) + " · " + weather.sunText(day0.sunset) : "—" }
        ]

        width: parent ? parent.width : 300
        height: panel.tilesHeight
        radius: 12
        color: "transparent"

        Grid {
            x: 12
            y: 12
            columns: 2
            spacing: 6
            Repeater {
                model: tiles.items
                Rectangle {
                    required property var modelData
                    width: (tiles.width - 24 - 6) / 2
                    height: 40
                    radius: 6
                    // No resting fill: a block inside a card (entry `surfaces`).
                    color: "transparent"
                    Rectangle {
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        width: 26
                        height: 26
                        radius: 6
                        color: theme.softIconWell
                        UiIcon { anchors.centerIn: parent; theme: weather.theme; name: parent.parent.modelData.i; size: 16; color: theme.fgMuted }
                    }
                    Column {
                        x: 42
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: parent.parent.modelData.l
                            color: theme.fgMuted
                            font.family: theme.uiFontFamily
                            font.pixelSize: NotchMetrics.fontMicro
                        }
                        Text {
                            text: parent.parent.modelData.v
                            color: theme.fg
                            font.family: theme.uiFontFamily
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }

    // --- Empty / error state ---
    Rectangle {
        visible: !weather.fc
        width: parent.width
        height: 130
        radius: 12
        color: theme.sectionFill
        Column {
            anchors.centerIn: parent
            spacing: 8
            UiIcon { anchors.horizontalCenter: parent.horizontalCenter; theme: weather.theme; name: "cloud"; size: 20; color: theme.fgMuted }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: panel.places.length === 0 ? "Add a place to see the weather"
                    : panel.weatherLoading ? "Loading forecast…" : "No forecast yet"
                color: theme.fg
                font.family: theme.uiFontFamily
                font.pixelSize: 13
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !!(panel.weatherBody && panel.weatherBody.error)
                text: panel.weatherBody ? panel.weatherBody.error : ""
                color: theme.fgMuted
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
            }
            NotchIconButton {
                anchors.horizontalCenter: parent.horizontalCenter
                theme: weather.theme
                icon: panel.places.length === 0 ? "plus" : "refresh"
                label: panel.places.length === 0 ? "Add a place" : "Retry"
                tone: "accent"
                emphasis: true
                onClicked: panel.places.length === 0 ? panel.pushView("places") : panel.requestWeather(true)
            }
        }
    }

    Column {
        visible: !!weather.fc
        anchors.fill: parent
        spacing: 0
        Row {
            width: parent.width
            spacing: 6
            UiTabStrip {
                folder: true
                width: parent.width - 32
                theme: weather.theme
                tabs: ["Now", "Hourly", "7 days"]
                currentIndex: panel.weatherSeg
                onTabSelected: i => panel.weatherSeg = i
            }
            UiIconButton {
                anchors.verticalCenter: parent.verticalCenter
                theme: weather.theme
                icon: "public"
                label: "Places"
                tone: "accent"
                onClicked: panel.pushView("places")
            }
        }

        // The one section under the folder tabs (entry `surfaces`).
        UiSection {
            width: parent.width
            height: parent.height - panel.folderHeight
            theme: weather.theme
            // The first tab runs into the section.
            squareStart: panel.weatherSeg === 0

            NotchViewPane {
                anchors.fill: parent
                active: panel.weatherSeg === 0
                slideDirection: 1
                Column {
                    anchors.fill: parent
                    spacing: 0
                    ScrubCard { }
                    MetricTiles { }
                }
            }

            NotchViewPane {
                anchors.fill: parent
                active: panel.weatherSeg === 1
                slideDirection: 1
                Column {
                    anchors.fill: parent
                    spacing: 0
                    ScrubCard { large: true }
                    Rectangle {
                        width: parent.width
                        height: 40
                        radius: 12
                        color: "transparent"
                        Row {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            UiIcon { anchors.verticalCenter: parent.verticalCenter; theme: weather.theme; name: "rainy"; size: 16; color: theme.accent }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: weather.rainInsight
                                color: theme.fg
                                font.family: theme.uiFontFamily
                                font.pixelSize: 12
                            }
                        }
                    }
                }
            }

            NotchViewPane {
                anchors.fill: parent
                active: panel.weatherSeg === 2
                slideDirection: 1
                Rectangle {
                    width: parent.width
                    height: panel.dayListHeight
                    radius: 12
                    color: "transparent"

                    Column {
                        x: 12
                        y: 12
                        width: parent.width - 24
                        // `Min` and `Max` stand over their columns (entry `range-bar`).
                        Item {
                            width: parent.width
                            height: 14
                            UiSectionLabel {
                                height: 14
                                theme: weather.theme
                                text: "Next 7 days"
                            }
                            Text {
                                x: 72
                                width: 28
                                anchors.verticalCenter: parent.verticalCenter
                                horizontalAlignment: Text.AlignRight
                                text: "Min"
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontMicro
                            }
                            Text {
                                x: parent.width - 58
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Max"
                                color: theme.fgMuted
                                font.family: theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontMicro
                            }
                        }
                        Repeater {
                            model: weather.fc ? weather.fc.daily : []
                            Row {
                                id: dayRow
                                required property var modelData
                                required property int index
                                height: 26
                                spacing: 8
                                readonly property var allMin: weather.fc.daily.map(d => d.min)
                                readonly property var allMax: weather.fc.daily.map(d => d.max)
                                readonly property real lo: Math.min.apply(null, allMin)
                                readonly property real hi: Math.max.apply(null, allMax)
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 40
                                    text: dayRow.index === 0 ? "Today"
                                        : NotchDates.dayShort[NotchDates.weekday(NotchDates.keyOfWall(NotchDates.placeWall(dayRow.modelData.t * 1000, panel.offsetSec)))]
                                    color: theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                    font.weight: dayRow.index === 0 ? Font.DemiBold : Font.Normal
                                }
                                UiIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    theme: weather.theme
                                    name: weather.weatherIcon(panel.glyphFor(dayRow.modelData.icon, true))
                                    size: 16
                                    color: theme.accent
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 28
                                    horizontalAlignment: Text.AlignRight
                                    text: panel.degrees(dayRow.modelData.min)
                                    color: theme.fgMuted
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                }
                                UiRangeBar {
                                    // The bar takes what the other columns leave: day, icon, the two values, the rain and the gaps.
                                    width: dayRow.parent.width - 174
                                    anchors.verticalCenter: parent.verticalCenter
                                    theme: weather.theme
                                    min: dayRow.modelData.min
                                    max: dayRow.modelData.max
                                    weekMin: dayRow.lo
                                    weekMax: dayRow.hi
                                    now: dayRow.index === 0 && weather.fc.current ? weather.fc.current.temp : NaN
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 24
                                    text: panel.degrees(dayRow.modelData.max)
                                    color: theme.fg
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontBody
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: dayRow.modelData.rain >= 30
                                    text: Math.round(dayRow.modelData.rain) + "%"
                                    color: theme.accent
                                    font.family: theme.uiFontFamily
                                    font.pixelSize: NotchMetrics.fontMicro
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
