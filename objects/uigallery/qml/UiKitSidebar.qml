// Collapsible side menu of the UI kit gallery: groups that open like an
// accordion and hold the items below them. The owner gives `groups`
// ([{ title, items: [{ title }] }]) and reacts to `itemClicked(group, item)`
// and `groupClicked(group)`. Slides closed to zero width so the page next to
// it gets the room.
import QtQuick
import "../../uikit/qml"
import "../../uikit/qml/ui"

Item {
    id: side

    property var groups: []
    // Highlighted item and the group that is open.
    property int currentGroup: -1
    property int currentItem: -1
    property bool open: true
    readonly property var chrome: UiKitState.chrome

    signal itemClicked(int group, int item)
    signal groupClicked(int group)

    // Groups opened or closed by the user; the current group is always open.
    property var expanded: ({})

    function isExpanded(g) {
        return g === currentGroup || expanded[g] === true;
    }

    width: open ? 270 : 0
    clip: true
    Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

    Flickable {
        anchors.fill: parent
        anchors.rightMargin: 12
        contentHeight: col.height + 20
        boundsBehavior: Flickable.StopAtBounds
        clip: true

        Column {
            id: col
            width: 250
            spacing: 4

            Repeater {
                model: side.groups
                Column {
                    id: grp
                    required property var modelData
                    required property int index
                    width: col.width

                    Rectangle {
                        width: parent.width
                        height: 34
                        radius: 10
                        color: groupMouse.containsMouse ? side.chrome.softHover : (grp.index === side.currentGroup ? side.chrome.softCard : "transparent")

                        UiIcon {
                            theme: side.theme
                            x: 10
                            anchors.verticalCenter: parent.verticalCenter
                            name: side.isExpanded(grp.index) ? "expand_more" : "chevron_right"
                            size: 16
                            color: side.chrome.fgMuted
                        }
                        Text {
                            x: 32
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 80
                            text: grp.modelData.title
                            elide: Text.ElideRight
                            color: grp.index === side.currentGroup ? side.chrome.accent : side.chrome.fg
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            visible: grp.modelData.items.length > 0
                            text: grp.modelData.items.length
                            color: side.chrome.fgMuted
                            font.pixelSize: 10
                        }
                        MouseArea {
                            id: groupMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const next = Object.assign({}, side.expanded);
                                next[grp.index] = !side.isExpanded(grp.index);
                                side.expanded = next;
                                side.groupClicked(grp.index);
                            }
                        }
                    }

                    Column {
                        visible: side.isExpanded(grp.index)
                        width: parent.width
                        leftPadding: 14

                        Repeater {
                            model: grp.modelData.items
                            Column {
                                id: entry
                                required property var modelData
                                required property int index
                                readonly property bool newSection: (modelData.section || "") !== "" && (index === 0 || (grp.modelData.items[index - 1].section || "") !== modelData.section)
                                width: col.width - 14

                                Text {
                                    visible: entry.newSection
                                    height: visible ? 24 : 0
                                    x: 12
                                    verticalAlignment: Text.AlignBottom
                                    text: entry.modelData.section || ""
                                    color: side.chrome.fgMuted
                                    font.pixelSize: 9
                                    font.weight: Font.Bold
                                    font.letterSpacing: 1.0
                                    font.capitalization: Font.AllUppercase
                                }

                            Rectangle {
                                width: parent.width
                                height: 28
                                radius: 8
                                color: side.currentGroup === grp.index && side.currentItem === index ? side.chrome.softAccent
                                    : itemMouse.containsMouse ? side.chrome.softHover : "transparent"
                                Text {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 20
                                    text: modelData.title
                                    elide: Text.ElideRight
                                    color: side.currentGroup === grp.index && side.currentItem === index ? side.chrome.accent : side.chrome.fg
                                    font.pixelSize: 11
                                }
                                MouseArea {
                                    id: itemMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: side.itemClicked(grp.index, index)
                                }
                            }
                            }
                        }
                    }
                }
            }
        }
    }
}
