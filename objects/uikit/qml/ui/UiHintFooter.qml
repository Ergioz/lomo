// The decided hint footer and keycap (entry `hint-footer`) as a real component: 22px compact collapsible bar (no hairline, 16px rotating chevron, spacing 4/6) with flat borderless r4 `softDeep` keycaps.
import QtQuick

Item {
    id: root

    required property var theme
    property var rows: []           // [[{ key, label }, { key, label }], ...]
    property bool expanded: false
    property string toggleKey: "?"

    signal toggleRequested()

    implicitWidth: 280
    implicitHeight: col.implicitHeight
    height: col.implicitHeight
    clip: true

    component Keycap: Rectangle {
        property string label: ""
        implicitWidth: Math.max(16, kTxt.implicitWidth + 8)
        implicitHeight: 16
        radius: 4
        color: root.theme.softDeep

        Text {
            id: kTxt
            anchors.centerIn: parent
            text: label
            color: root.theme.fgMuted
            font.family: root.theme.uiFontFamily
            font.pixelSize: 9
            font.weight: Font.Bold
            font.letterSpacing: 0.3
        }
    }

    Column {
        id: col
        width: parent.width
        spacing: 6

        Rectangle {
            id: trigger
            width: parent.width
            height: 22
            radius: 4
            color: triggerMouse.containsMouse ? root.theme.softHover : "transparent"

            Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Keycap {
                    label: root.toggleKey
                    anchors.verticalCenter: parent.verticalCenter
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.expanded ? "Hide shortcuts" : "Shortcuts"
                    color: triggerMouse.containsMouse ? root.theme.fg : root.theme.fgMuted
                    font.family: root.theme.uiFontFamily
                    font.pixelSize: 10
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
                color: triggerMouse.containsMouse ? root.theme.fg : root.theme.fgMuted

                Behavior on rotation { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            }

            MouseArea {
                id: triggerMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.expanded = !root.expanded;
                    root.toggleRequested();
                }
            }
        }

        Column {
            visible: root.expanded && root.rows.length > 0
            width: parent.width
            leftPadding: 4
            rightPadding: 4
            spacing: 6

            Repeater {
                model: root.rows
                delegate: Item {
                    required property var modelData
                    width: col.width - 8
                    height: 16

                    Row {
                        visible: modelData.length > 0
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Keycap {
                            label: modelData.length > 0 ? String(modelData[0].key) : ""
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.length > 0 ? String(modelData[0].label) : ""
                            color: root.theme.fgMuted
                            font.family: root.theme.uiFontFamily
                            font.pixelSize: 10
                            font.weight: Font.Medium
                        }
                    }

                    Row {
                        visible: modelData.length > 1
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4

                        Keycap {
                            label: modelData.length > 1 ? String(modelData[1].key) : ""
                            anchors.verticalCenter: parent.verticalCenter
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.length > 1 ? String(modelData[1].label) : ""
                            color: root.theme.fgMuted
                            font.family: root.theme.uiFontFamily
                            font.pixelSize: 10
                            font.weight: Font.Medium
                        }
                    }
                }
            }
        }
    }
}
