// Collapsible external keyboard shortcut footer for notch panels and submenus.
// Collapsed by default to a slim disclosure bar (`[?] Shortcuts  ⌄`); pressing
// `?` or clicking the bar expands the full shortcut rows in-flow (the notch
// springs smoothly via Island.targetHeight with zero overlay clipping).
// Rows are justified (space-between) across the full panel width.
//
// Props:
//   rows: array of rows, each row an array of { key: "⇧+⇥", label: "Widget" }.
//         Keys containing "+" are split into separate NotchKeycaps joined by "+".
import QtQuick
import QtQuick.Layouts

Item {
    id: root

    required property var theme
    property var rows: []
    property bool expanded: false
    property string toggleKey: "?"

    signal toggleRequested()

    readonly property int rowCount: rows ? rows.length : 0
    readonly property int collapsedHeight: NotchFormat.hintFooterHeight(rowCount, false)
    readonly property int expandedHeight: NotchFormat.hintFooterHeight(rowCount, true)

    height: expanded ? expandedHeight : collapsedHeight
    implicitHeight: height
    clip: true

    Behavior on height {
        NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
    }

    // Subtle top hairline removed (entry `hint-footer`: flat, no hairline).
    Rectangle {
        visible: false
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: root.theme.softBorder
    }

    // Slim clickable disclosure row (always at top so toggling never shifts cursor target)
    Rectangle {
        id: triggerBar
        z: 2
        visible: root.rowCount > 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.topMargin: 2
        height: 20
        radius: 6
        color: triggerMouse.containsMouse ? root.theme.softHover : root.theme.softClear

        Behavior on color { ColorAnimation { duration: 120 } }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 5

            NotchKeycap {
                anchors.verticalCenter: parent.verticalCenter
                theme: root.theme
                label: root.toggleKey
                compact: true
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.expanded ? "Hide shortcuts" : "Shortcuts"
                color: triggerMouse.containsMouse ? root.theme.fg : root.theme.fgMuted
                opacity: triggerMouse.containsMouse ? 1.0 : 0.85
                font.family: root.theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
                font.weight: Font.Medium
            }
        }

        NotchGlyph {
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            name: "chevron_down"
            color: triggerMouse.containsMouse ? root.theme.fg : root.theme.fgMuted
            size: 13
            rotation: root.expanded ? 180 : 0

            Behavior on rotation {
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }
        }

        MouseArea {
            id: triggerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggleRequested()
        }
    }

    // Expanded justified shortcut rows (space-between across full panel width)
    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 4
        anchors.rightMargin: 4
        anchors.top: triggerBar.bottom
        anchors.topMargin: 5
        spacing: 5
        opacity: root.expanded ? 1 : 0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation { duration: 140; easing.type: Easing.OutQuad }
        }

        Repeater {
            model: root.rows
            delegate: RowLayout {
                id: hintRow
                required property var modelData
                width: parent.width
                height: 16
                spacing: 0

                Repeater {
                    model: hintRow.modelData
                    delegate: RowLayout {
                        id: hintItem
                        required property var modelData
                        required property int index
                        readonly property bool isLast: index === hintRow.modelData.length - 1
                        readonly property var keyParts: String(modelData.key || "").split("+")
                        Layout.fillWidth: !isLast
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 0

                        Row {
                            height: 16
                            spacing: 4

                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2

                                Repeater {
                                    model: hintItem.keyParts
                                    delegate: Row {
                                        required property var modelData
                                        required property int index
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 2

                                        Text {
                                            visible: index > 0
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "+"
                                            color: root.theme.fgMuted
                                            opacity: 0.75
                                            font.family: root.theme.uiFontFamily
                                            font.pixelSize: NotchMetrics.fontMicro
                                            font.weight: Font.Bold
                                        }

                                        NotchKeycap {
                                            anchors.verticalCenter: parent.verticalCenter
                                            theme: root.theme
                                            label: String(modelData)
                                            compact: true
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: hintItem.modelData.label
                                color: root.theme.fgMuted
                                opacity: 0.85
                                font.family: root.theme.uiFontFamily
                                font.pixelSize: NotchMetrics.fontCaption
                                font.weight: Font.Medium
                            }
                        }

                        Item {
                            visible: !isLast
                            Layout.fillWidth: true
                            Layout.minimumWidth: 6
                        }
                    }
                }
            }
        }
    }
}
