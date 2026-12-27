// The decided menu (entry `menu`): a flat card of radius 12 and padding 6, rows 30 high with radius 6, an icon well of 22, a title, a key cap or a chevron at the right; groups told apart by a caption and 12 of space, no lines. The pointer gives the current row a tone, the keys add the 2px accent bar.
import QtQuick

Rectangle {
    id: menu

    // A NotchTheme.
    property var theme
    // One object per line: `{gap: true}`, `{caption: "LINK"}` or `{icon, title, key?, more?, danger?, disabled?}`.
    property var rows: []
    // The current row, and whether the keys put it there.
    property int currentIndex: -1
    property bool keys: false

    signal triggered(int index)

    implicitWidth: 244
    implicitHeight: column.height + 12
    radius: 12
    color: theme.softCard
    focus: true

    function selectable(i) {
        const r = rows[i];
        return r !== undefined && r.title !== undefined && !r.disabled;
    }
    function move(step) {
        let i = currentIndex;
        for (let n = 0; n < rows.length; n++) {
            i = (i + step + rows.length) % rows.length;
            if (selectable(i)) {
                currentIndex = i;
                keys = true;
                return;
            }
        }
    }

    Keys.onUpPressed: move(-1)
    Keys.onDownPressed: move(1)
    Keys.onReturnPressed: if (selectable(currentIndex)) triggered(currentIndex)
    Keys.onSpacePressed: if (selectable(currentIndex)) triggered(currentIndex)

    Column {
        id: column
        x: 6
        y: 6
        width: parent.width - 12

        Repeater {
            model: menu.rows

            Item {
                id: line
                required property var modelData
                required property int index
                readonly property bool isRow: modelData.title !== undefined
                readonly property bool current: index === menu.currentIndex && menu.selectable(index)
                readonly property color tone: modelData.danger ? menu.theme.danger : menu.theme.fg

                width: column.width
                height: modelData.gap ? 12 : (modelData.caption !== undefined ? 22 : 30)
                opacity: modelData.disabled ? 0.5 : 1

                Text {
                    visible: line.modelData.caption !== undefined
                    x: 8
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 4
                    text: line.modelData.caption || ""
                    color: menu.theme.fgMuted
                    font.family: menu.theme.uiFontFamily
                    font.pixelSize: 9
                    font.weight: Font.Bold
                    font.letterSpacing: 1
                }

                Rectangle {
                    anchors.fill: parent
                    visible: line.isRow
                    radius: 6
                    color: line.modelData.danger ? menu.theme.softDanger : (line.current ? menu.theme.softHover : "transparent")
                }
                Rectangle {
                    visible: line.current && menu.keys
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: 14
                    radius: 1
                    color: menu.theme.accent
                }
                Rectangle {
                    visible: line.isRow
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    radius: 4
                    color: menu.theme.softIconWell
                    UiIcon {
                        anchors.centerIn: parent
                        theme: menu.theme
                        name: line.modelData.icon || ""
                        size: 16
                        color: line.modelData.danger ? menu.theme.danger : menu.theme.fgMuted
                    }
                }
                Text {
                    visible: line.isRow
                    x: 34
                    width: parent.width - 34 - 48
                    anchors.verticalCenter: parent.verticalCenter
                    text: line.modelData.title || ""
                    elide: Text.ElideRight
                    color: line.tone
                    font.family: menu.theme.uiFontFamily
                    font.pixelSize: 11
                    font.weight: Font.Medium
                }
                Rectangle {
                    visible: !!line.modelData.key
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: cap.implicitWidth + 8
                    height: 16
                    radius: 4
                    color: menu.theme.softDeep
                    Text {
                        id: cap
                        anchors.centerIn: parent
                        text: line.modelData.key || ""
                        color: menu.theme.fgMuted
                        font.family: menu.theme.uiFontFamily
                        font.pixelSize: 9
                        font.weight: Font.Bold
                    }
                }
                UiIcon {
                    visible: !!line.modelData.more
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    theme: menu.theme
                    name: "chevron_right"
                    size: 16
                    color: menu.theme.fgMuted
                }

                MouseArea {
                    anchors.fill: parent
                    enabled: menu.selectable(line.index)
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: {
                        menu.currentIndex = line.index;
                        menu.keys = false;
                    }
                    onClicked: menu.triggered(line.index)
                }
            }
        }
    }
}
