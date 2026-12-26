// The calendar month of the Today page: it turns a year and a month into the days of `UiMonthGrid` (Monday first, 5 or 6 weeks), with the owner's event marks and the holidays. It never owns the selection: it reports `daySelected` and the owner decides what happens.
import QtQuick
import "../../../uikit/qml/ui"

UiMonthGrid {
    id: grid

    property int year: 2026
    // Zero-based month, like JavaScript `Date`.
    property int month: 0
    property string todayKey: ""
    property string selectedKey: ""
    // The day the keys are on ("" = none).
    property string focusedKey: ""
    // key -> array of marker tones (0 = accent, 1 = secondary), up to 3.
    property var marks: ({})
    // key -> holiday name; those days and Sundays use the warning tone.
    property var holidays: ({})

    signal daySelected(string key)

    readonly property var cells: NotchDates.monthCells(year, month).cells

    flat: true
    title: NotchDates.monthNames[month] + " " + year
    weekdays: NotchDates.dayLetters
    days: cells.map(c => ({
        d: c.day,
        inM: c.inMonth,
        tones: marks[c.key] || [],
        hol: holidays[c.key] !== undefined || NotchDates.weekday(c.key) === 6,
        now: c.key === todayKey,
        sel: c.key === selectedKey,
        foc: c.key === focusedKey
    }))
    onDayClicked: index => daySelected(cells[index].key)
}
