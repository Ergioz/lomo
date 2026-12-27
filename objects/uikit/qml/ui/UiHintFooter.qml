// The decided hint footer and keycap (entry `hint-footer`) as a real component: a 22 high disclosure bar (`[?] Shortcuts`, a 16 chevron) and, expanded, one justified row per entry of `rows`; flat r4 `softDeep` keycaps, 6 between rows, 4 between key and label. The owner holds `expanded` and flips it on `toggleRequested`; `NotchFormat.hintFooterHeight` is its height.
import QtQuick
import QtQuick.Layouts
import ".."

Item {
    id: root

    required property var theme
    // Rows of { key, label }; a "+" in `key` splits it into one cap per part.
    property var rows: []
    property bool expanded: false
    property string toggleKey: "?"
    signal toggleRequested()

    implicitWidth: 280
    implicitHeight: NotchFormat.hintFooterHeight(rows ? rows.length : 0, expanded)
    height: implicitHeight
    clip: true

    Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    component Keycap: Rectangle {
        property string label: ""
        implicitWidth: Math.max(16, keyText.implicitWidth + 8)
        implicitHeight: 16
        radius: 4
        color: root.theme.softDeep
        Text {
            id: keyText
            anchors.centerIn: parent
            // Google Sans Flex has no crisp escape symbol.
            text: parent.label === "\u238b" ? "Esc" : parent.label
            color: root.theme.fgMuted
            font.family: root.theme.uiFontFamily
            font.pixelSize: 9
            font.weight: Font.Bold
        }
    }

    Rectangle {
        visible: root.rows && root.rows.length > 0
        width: parent.width
        height: 22
        radius: 4
        color: pointer.containsMouse ? root.theme.softHover : root.theme.softClear
        Behavior on color { ColorAnimation { duration: 120 } }

        Row {
            x: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Keycap {
                label: root.toggleKey
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.expanded ? "Hide shortcuts" : "Shortcuts"
                color: pointer.containsMouse ? root.theme.fg : root.theme.fgMuted
                font.family: root.theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
                font.weight: Font.Medium
            }
        }
        UiIcon {
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            theme: root.theme
            name: "expand_more"
            size: 16
            rotation: root.expanded ? 180 : 0
            color: pointer.containsMouse ? root.theme.fg : root.theme.fgMuted
            Behavior on rotation { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
        }
        MouseArea {
            id: pointer
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleRequested()
        }
    }

    Column {
        x: 4
        y: 28
        width: parent.width - 8
        spacing: 6
        opacity: root.expanded ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 140 } }

        Repeater {
            model: root.rows
            delegate: RowLayout {
                id: hintRow
                required property var modelData
                width: parent.width
                height: 16
                spacing: 0 // lint-ok: a justified row, the filler items make the space

                Repeater {
                    model: hintRow.modelData
                    delegate: RowLayout {
                        id: hint
                        required property var modelData
                        required property int index
                        readonly property bool last: index === hintRow.modelData.length - 1
                        Layout.fillWidth: !last
                        spacing: 0 // lint-ok: a justified row, the filler items make the space

                        Row {
                            spacing: 4
                            Row {
                                spacing: 3
                                Repeater {
                                    model: String(hint.modelData.key || "").split("+")
                                    Row {
                                        required property string modelData
                                        required property int index
                                        spacing: 3
                                        Text {
                                            visible: index > 0
                                            height: 16
                                            verticalAlignment: Text.AlignVCenter
                                            text: "+"
                                            color: root.theme.fgMuted
                                            font.family: root.theme.uiFontFamily
                                            font.pixelSize: 9
                                            font.weight: Font.Bold
                                        }
                                        Keycap { label: parent.modelData }
                                    }
                                }
                            }
                            Text {
                                height: 16
                                verticalAlignment: Text.AlignVCenter
                                text: hint.modelData.label
                                color: root.theme.fgMuted
                                font.family: root.theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                                font.weight: Font.Medium
                            }
                        }
                        Item {
                            visible: !hint.last
                            Layout.fillWidth: true
                            Layout.minimumWidth: 6
                        }
                    }
                }
            }
        }
    }
}
