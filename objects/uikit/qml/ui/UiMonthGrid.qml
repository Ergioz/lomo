// The decided month calendar grid (entry `month-grid`) as a real component: dense 26px `UiIconButton` header arrows, flat `r6` 26px day cells (`softAccent` + bold `accent` for today, `softHover` + semibold `fg` for selected, `theme.currentFill` for hover/focus (`softHover`, white in a light section), zero solid accent fill), and `spacing: 3` event dots.
import QtQuick

Rectangle {
    id: grid

    required property var theme
    property string title: "December 2026"
    property var days: []           // [{ d, inM, dot?, hol?, now?, sel?, foc? }]
    property var weekdays: ["M", "T", "W", "T", "F", "S", "S"]

    signal dayClicked(int day)
    signal monthStep(int delta)

    implicitWidth: 256
    implicitHeight: col.implicitHeight + 12
    width: implicitWidth
    height: implicitHeight
    radius: 12
    color: theme.softCard

    Column {
        id: col
        x: 6
        y: 6
        width: parent.width - 12
        spacing: 4

        Item {
            width: parent.width
            height: 26

            Text {
                x: 4
                anchors.verticalCenter: parent.verticalCenter
                text: grid.title
                color: grid.theme.fg
                font.family: grid.theme.uiFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 3
                UiIconButton { theme: grid.theme; icon: "chevron_left"; dense: true; onClicked: grid.monthStep(-1) }
                UiIconButton { theme: grid.theme; icon: "chevron_right"; dense: true; onClicked: grid.monthStep(1) }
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
                    required property var modelData
                    readonly property bool isNow: !!modelData.now
                    readonly property bool isSel: !!modelData.sel
                    readonly property bool isFoc: !!modelData.foc
                    readonly property int dotCount: modelData.dot || 0
                    width: col.width / 7
                    height: 26

                    Rectangle {
                        id: chip
                        anchors.centerIn: parent
                        width: 30
                        height: 26
                        radius: 6
                        color: isNow ? grid.theme.softAccent
                             : (isSel || isFoc || dayMouse.containsMouse ? grid.theme.currentFill(chip) : "transparent")

                        Text {
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: dotCount > 0 ? -2 : 0
                            text: modelData.d
                            opacity: modelData.inM ? 1.0 : 0.35
                            color: isNow ? grid.theme.accent
                                 : isSel ? grid.theme.fg
                                 : modelData.hol ? grid.theme.warning : grid.theme.fg
                            font.family: grid.theme.uiFontFamily
                            font.pixelSize: 11
                            font.weight: isNow ? Font.Bold : (isSel ? Font.DemiBold : Font.Normal)
                        }

                        Row {
                            visible: dotCount > 0
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 3
                            spacing: 3
                            Repeater {
                                model: dotCount
                                Rectangle {
                                    width: 3
                                    height: 3
                                    radius: 1.5
                                    color: grid.theme.accent
                                }
                            }
                        }

                        MouseArea {
                            id: dayMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: grid.dayClicked(modelData.d)
                        }
                    }
                }
            }
        }
    }
}
