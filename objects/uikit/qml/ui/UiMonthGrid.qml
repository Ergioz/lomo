// The decided month calendar grid (entry `month-grid`) as a real component: the title and an optional hint, dense month arrows, weekday letters and r6 26 high day cells. Today is `softAccentFill` with a bold accent number, the selected day the current tone with a semibold number, the keys add the 2px accent bar, event dots are 3 apart. The owner computes the days and keeps the selection; `flat` drops the card when the grid sits in a section.
import QtQuick

Rectangle {
    id: grid

    required property var theme
    property string title: "December 2026"
    property string titleHint: ""
    // [{ d, inM, tones?, hol?, now?, sel?, foc? }], seven per row; `tones` is a list of 0 (accent) and 1 (secondary), one dot each.
    property var days: []
    property var weekdays: ["M", "T", "W", "T", "F", "S", "S"]
    property bool flat: false

    signal dayClicked(int index)
    signal monthStep(int delta)

    readonly property int inset: flat ? 0 : 6

    implicitWidth: 256
    implicitHeight: col.implicitHeight + 2 * inset
    radius: 12
    color: flat ? "transparent" : theme.softCard

    Column {
        id: col
        x: grid.inset
        y: grid.inset
        width: parent.width - 2 * grid.inset
        spacing: 4

        Item {
            width: parent.width
            height: 26

            Row {
                x: grid.flat ? 0 : 4
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Text {
                    text: grid.title
                    color: grid.theme.fg
                    font.family: grid.theme.uiFontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
                Text {
                    anchors.baseline: parent.children[0].baseline
                    visible: grid.titleHint !== ""
                    text: grid.titleHint
                    color: grid.theme.fgMuted
                    font.family: grid.theme.uiFontFamily
                    font.pixelSize: 10
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                UiIconButton { theme: grid.theme; icon: "chevron_left"; onClicked: grid.monthStep(-1) }
                UiIconButton { theme: grid.theme; icon: "chevron_right"; onClicked: grid.monthStep(1) }
            }
        }

        Row {
            width: parent.width
            height: 14
            Repeater {
                model: grid.weekdays
                Text {
                    required property string modelData
                    width: col.width / 7
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData
                    color: grid.theme.fgMuted
                    font.family: grid.theme.uiFontFamily
                    font.pixelSize: 9
                    font.weight: Font.Medium
                }
            }
        }

        Grid {
            width: parent.width
            columns: 7
            Repeater {
                model: grid.days
                delegate: Item {
                    id: day
                    required property var modelData
                    required property int index
                    readonly property bool isNow: !!modelData.now
                    readonly property bool isSel: !!modelData.sel
                    readonly property bool isFoc: !!modelData.foc
                    readonly property var tones: modelData.tones || []
                    width: col.width / 7
                    height: 26

                    Rectangle {
                        id: chip
                        anchors.centerIn: parent
                        width: 30
                        height: 26
                        radius: 6
                        color: day.isNow ? grid.theme.softAccentFill
                            : (day.isSel || day.isFoc || pointer.containsMouse ? grid.theme.currentFill(chip) : grid.theme.softClear)

                        Rectangle {
                            visible: day.isFoc
                            anchors.verticalCenter: parent.verticalCenter
                            width: 2
                            height: 12
                            radius: 1
                            color: grid.theme.accent
                        }
                        Text {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: day.tones.length > 0 ? -2 : 0
                            text: day.modelData.d
                            opacity: day.modelData.inM ? 1.0 : 0.35
                            color: day.isNow ? grid.theme.accent
                                : (day.modelData.hol && !day.isSel ? grid.theme.warning : grid.theme.fg)
                            font.family: grid.theme.uiFontFamily
                            font.pixelSize: 11
                            font.weight: day.isNow ? Font.Bold : (day.isSel ? Font.DemiBold : Font.Normal)
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3
                            spacing: 3
                            Repeater {
                                model: day.tones
                                Rectangle {
                                    required property int modelData
                                    width: 3
                                    height: 3
                                    radius: 1.5
                                    color: modelData === 1 ? grid.theme.secondary : grid.theme.accent
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: pointer
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: grid.dayClicked(day.index)
                    }
                }
            }
        }
    }
}
