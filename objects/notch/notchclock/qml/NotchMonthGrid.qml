// Shared month calendar: title with month arrows, weekday letters and a
// Monday-first day grid of 5 or 6 rows. Marks (dots) come from the owner,
// holidays tint the day number, optional ISO week numbers sit in a quiet left
// gutter. The grid never owns the selection: it reports `daySelected` and the
// owner decides what happens (select, open the calendar).
import QtQuick
import "../../../uikit/qml"
import "../../../uikit/qml/ui"

Item {
    id: grid

    required property var theme
    property int year: 2026
    // Zero-based month, like JavaScript `Date`.
    property int month: 0
    property string todayKey: ""
    property string selectedKey: ""
    // Day shown with the 1.5px keyboard-focus outline ("" = none).
    property string focusedKey: ""
    // key -> array of marker tones (0 = accent, 1 = secondary), up to 3.
    property var marks: ({})
    // key -> holiday name; those days use the warning tone.
    property var holidays: ({})
    property bool weekNumbers: false
    property int cellHeight: 26
    // Optional text in the title row after the month name (e.g. "Week 51").
    property string titleHint: ""

    signal daySelected(string key)
    signal monthStep(int delta)

    readonly property var month_: NotchDates.monthCells(year, month)
    readonly property int gutter: weekNumbers ? 20 : 0
    readonly property real colWidth: (width - gutter) / 7

    implicitHeight: 24 + 4 + 14 + 4 + month_.rows * cellHeight

    Item {
        id: titleRow
        width: parent.width
        height: 24

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: NotchDates.monthNames[grid.month] + " " + grid.year
                color: grid.theme.fg
                font.family: grid.theme.uiFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: grid.titleHint !== ""
                text: grid.titleHint
                color: grid.theme.fgMuted
                font.family: grid.theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
            }
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            UiIconButton { theme: grid.theme; icon: "chevron_left"; onClicked: grid.monthStep(-1) }
            UiIconButton { theme: grid.theme; icon: "chevron_right"; onClicked: grid.monthStep(1) }
        }
    }

    Row {
        id: weekdays
        y: 28
        width: parent.width
        height: 14
        leftPadding: grid.gutter
        Repeater {
            model: NotchDates.dayLetters
            Text {
                required property string modelData
                width: grid.colWidth
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: grid.theme.fgMuted
                font.family: grid.theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontMicro
            }
        }
    }

    Column {
        visible: grid.weekNumbers
        y: 46
        width: grid.gutter
        Repeater {
            model: grid.weekNumbers ? grid.month_.rows : 0
            Text {
                required property int index
                width: grid.gutter
                height: grid.cellHeight
                verticalAlignment: Text.AlignVCenter
                text: NotchDates.isoWeek(grid.month_.cells[index * 7].key)
                color: grid.theme.fgMuted
                opacity: 0.6
                font.family: grid.theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontMicro
            }
        }
    }

    Grid {
        x: grid.gutter
        y: 46
        columns: 7
        Repeater {
            model: grid.month_.cells
            Item {
                id: cell
                required property var modelData
                readonly property bool isToday: modelData.key === grid.todayKey
                readonly property bool isSelected: modelData.key === grid.selectedKey
                readonly property bool isHoliday: grid.holidays[modelData.key] !== undefined
                    || NotchDates.weekday(modelData.key) === 6
                readonly property var tones: grid.marks[modelData.key] || []

                width: grid.colWidth
                height: grid.cellHeight

                Rectangle {
                    anchors.centerIn: parent
                    width: 30
                    height: grid.cellHeight - 2
                    radius: 6
                    color: cell.isToday ? grid.theme.accent
                        : cell.isSelected ? grid.theme.softAccent
                        : cellMouse.containsMouse ? grid.theme.currentFill(cell) : grid.theme.softClear
                    border.width: grid.focusedKey === cell.modelData.key ? 1.5 : 0
                    border.color: grid.theme.accent

                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData.day
                        opacity: cell.modelData.inMonth ? 1.0 : 0.35
                        color: cell.isToday ? grid.theme.accentFg
                            : cell.isSelected ? grid.theme.accent
                            : cell.isHoliday ? grid.theme.warning : grid.theme.fg
                        font.family: grid.theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: cell.isToday ? Font.Bold : Font.Normal
                    }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 1
                        spacing: 2
                        Repeater {
                            model: cell.tones
                            Rectangle {
                                required property int modelData
                                width: 3
                                height: 3
                                radius: 1.5
                                color: cell.isToday ? grid.theme.accentFg
                                    : modelData === 1 ? grid.theme.secondary : grid.theme.accent
                            }
                        }
                    }
                }

                MouseArea {
                    id: cellMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: grid.daySelected(cell.modelData.key)
                }
            }
        }
    }
}
