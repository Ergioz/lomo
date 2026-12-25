// UI kit › Data and media: gauges, charts, calendars, lists and the media widgets.
// Each Specimen shows one shared component on the notch surface, one under the other.
import QtQuick
import QtQuick.Shapes
import "../../notch/notchclock/qml"
import "../../notch/notchmedia/qml"
import "../../uikit/qml"

Column {
    spacing: 44

    UiKitSpecimen { title: "NotchScrubber"; status: "shared"; where: "Media position (drag the track)"; sample: cScrubber }
    UiKitSpecimen { title: "NotchRingGauge"; status: "shared"; where: "Monitor tab: CPU and GPU; plain mode is the Focus countdown (tint = phase colour)"; sample: cRing }
    UiKitSpecimen { title: "NotchBandChart"; status: "shared"; where: "Wellbeing: screen time hours and weeks against a baseline, focus history; owner picks which of more/less is good"; sample: cBand }
    UiKitSpecimen { title: "NotchScrubChart"; status: "shared"; where: "Clock › Weather: 24h chart (hover or drag moves the cursor)"; sample: cScrub }
    UiKitSpecimen { title: "NotchMonthGrid"; status: "shared"; where: "Clock › Today: month with marks, holidays and week numbers"; sample: cMonth }
    UiKitSpecimen { title: "NotchControlAudioList"; status: "shared"; where: "Audio outputs, Media output and players"; sample: cList }
    UiKitSpecimen { title: "NotchWaveform"; status: "shared"; where: "Media hero (large) and idle media slot (compact)"; sample: cWave }

    Component {
        id: cBand
        Item {
            id: s
            property var theme
            implicitHeight: bandRow.implicitHeight
            Row {
                id: bandRow
                spacing: 24
                Column {
                    width: 300
                    spacing: 6
                    Text { text: "Screen time: more = warning, less = success"; color: s.theme.fgMuted; font.pixelSize: 10 }
                    NotchBandChart {
                        width: parent.width
                        theme: s.theme
                        cur: [4, 2, 0, 0, 0, 0, 0, 0, 6, 14, 22, 30, 24, 18, 28, 34, 30, 20, 12, 8, 0, 0, 0, 0]
                        prev: [6, 0, 0, 0, 0, 0, 0, 2, 10, 20, 26, 34, 30, 22, 30, 38, 34, 28, 20, 14, 10, 4, 0, 0]
                        labels: ["00", "06", "12", "18"]
                        selected: 15
                        focusBands: [[10.0, 10.42], [15.08, 15.5]]
                        showLegend: true
                        legendNote: "vs yesterday"
                    }
                }
                Column {
                    width: 300
                    spacing: 6
                    Text { text: "Focus: more = success, less = warning"; color: s.theme.fgMuted; font.pixelSize: 10 }
                    NotchBandChart {
                        width: parent.width
                        theme: s.theme
                        cur: [60, 95, 40, 120, 75, 20, 50]
                        prev: [45, 80, 70, 90, 75, 40, 35]
                        chartHeight: 40
                        gap: 8
                        labels: ["M", "T", "W", "T", "F", "S", "S"]
                        moreColor: s.theme.success
                        lessColor: s.theme.warning
                        showLegend: true
                        legendNote: "vs last week"
                    }
                }
            }
        }
    }

    Component {
        id: cRing
        Item {
            id: s
            property var theme
            implicitHeight: 64
            Row {
                spacing: 20
                NotchRingGauge { theme: s.theme; percent: 58 }
                NotchRingGauge { theme: s.theme; percent: 91 }
                NotchRingGauge { theme: s.theme; percent: 0; available: false }
                NotchRingGauge { theme: s.theme; plain: true; diameter: 64; strokeWidth: 6; percent: 60; label: "15:00"; labelSize: 14 }
                NotchRingGauge { theme: s.theme; plain: true; diameter: 64; strokeWidth: 6; percent: 35; label: "03:15"; labelSize: 14; tint: s.theme.secondary }
            }
        }
    }

    Component {
        id: cScrub
        Item {
            id: s
            property var theme
            property int idx: 8
            readonly property var vals: [2, 3, 4, 3, 2, 2, 1, 1, 1, 0, 0, -1, -1, -1, 0, 2, 3, 5, 6, 6, 5, 4, 3, 2]
            implicitHeight: chart.implicitHeight
            NotchScrubChart {
                id: chart
                width: s.width
                theme: s.theme
                values: s.vals
                minValue: -3
                maxValue: 7
                index: s.idx
                axisLabels: [{ index: 0, text: "Now" }, { index: 6, text: "20:00" }, { index: 12, text: "02:00" }, { index: 18, text: "08:00" }, { index: 23, text: "13:00" }]
                onIndexMoved: i => s.idx = i
            }
        }
    }

    Component {
        id: cMonth
        Item {
            id: s
            property var theme
            property string picked: "2026-12-18"
            implicitHeight: grid.implicitHeight
            NotchMonthGrid {
                id: grid
                width: s.width
                theme: s.theme
                year: 2026
                month: 11
                todayKey: "2026-12-16"
                selectedKey: s.picked
                focusedKey: s.picked
                weekNumbers: true
                titleHint: "Week 51"
                marks: ({ "2026-12-16": [0, 1, 0], "2026-12-18": [0, 0], "2026-12-22": [1] })
                holidays: NotchDates.holidays(2026)
                onDaySelected: key => s.picked = key
            }
        }
    }

    Component {
        id: cList
        Item {
            id: s
            property var theme
            implicitHeight: lst.contentHeight
            NotchControlAudioList {
                id: lst
                width: s.width
                height: contentHeight
                theme: s.theme
                title: "OUTPUT DEVICE"
                showFooter: false
                devices: [{ id: 1, nickname: "HDMI / DisplayPort 1" }, { id: 2, nickname: "Speaker" }, { id: 3, nickname: "Sony WH-1000XM5" }]
                defaultDevice: ({ id: 2 })
                viewFocused: true
                focusIndex: 2
                active: true
            }
        }
    }

    Component {
        id: cWave
        Item {
            id: s
            property var theme
            implicitHeight: 22
            Row {
                spacing: 24
                NotchWaveform { theme: s.theme; compact: false; playing: true }
                NotchWaveform { theme: s.theme; compact: false; playing: false }
                NotchWaveform { theme: s.theme; compact: true; playing: true }
            }
        }
    }

    Component {
        id: cScrubber
        Item {
            id: s
            property var theme
            property real r: 0.3
            implicitHeight: 18
            NotchScrubber {
                width: s.width
                theme: s.theme
                ratio: s.r
                length: 482
                seconds: s.r * 482
                playing: true
                onDragged: v => s.r = v
                onReleased: v => s.r = v
            }
        }
    }

}
