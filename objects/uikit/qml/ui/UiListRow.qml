// The decided list row (entry `list-row`) as a real component: 30 high, an icon well of 22 (inset 4), one line of title, the state that must always be seen at the right (children go to that slot). Hover (`current`) gets `softHover` tone only; keyboard focus (`keyboardFocused`) adds the 2px accent line with round ends, 14 high, on the left edge; either shows the detail after the title, behind a dot, in 10px muted.
import QtQuick

Item {
    id: row

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    // The Material Symbols ligature name of the icon in the well; "" draws an empty well.
    property string icon: ""
    property string title: ""
    // Shown only while the row is current.
    property string detail: ""
    // Hover (pointer) state: `softHover` tone only, no accent bar (entry `interaction-states`).
    property bool current: false
    // Keyboard focus state: `softHover` tone + 2px left `accent` bar (entry `interaction-states`).
    property bool keyboardFocused: false
    property bool clickable: true
    // Selected (a row of a choose-one list, entry `list-row`): the well turns `softAccent` with the icon in accent, the title is semibold, and a check in accent sits at the right edge, after the state slot.
    property bool selected: false
    // Active (the thing the row stands for is on: a connected network, a switch that is on, a running rule): the icon turns accent; the well and the title do not change. Not the same as `selected`, which marks the chosen row of a choose-one list.
    property bool active: false
    // Busy (waiting for an action to finish, entry `list-row`, chosen 2026-12-23 option C): trailing 10px `fgMuted` label + rotating 16px `accent` spinner at full opacity; clicks are blocked.
    property bool busy: false
    property string busyText: ""
    default property alias trailing: slot.data

    // The pointer moved over the row (the owner makes it current), the pointer left it; the row was clicked.
    signal pointerMoved()
    signal pointerLeft()
    signal clicked()

    width: parent ? parent.width : 300
    // Disabled (`enabled: false`, entry `interaction-states`): half opacity, no current tone, no click, not reachable with the keys.
    opacity: enabled ? 1 : 0.5
    readonly property bool keyLit: keyboardFocused && enabled
    readonly property bool lit: (current || keyboardFocused) && enabled
    height: 30

    Rectangle {
        anchors.fill: parent
        radius: 4
        color: row.lit ? row.theme.softHover : "transparent"
    }
    // Pressed (entry `interaction-states`): a 10 percent layer of `fg` over the row and a scale of 0.98, 120 ms.
    scale: area.pressed ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    Rectangle {
        anchors.fill: parent
        radius: 4
        visible: area.pressed
        color: Qt.rgba(row.theme.fg.r, row.theme.fg.g, row.theme.fg.b, 0.10)
    }
    Rectangle {
        visible: row.keyLit
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 14
        radius: 1
        color: row.theme.accent
    }
    Rectangle {
        id: well
        x: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 22
        height: 22
        radius: 4
        color: row.selected ? row.theme.softAccent : row.theme.softIconWell
        UiIcon {
            anchors.centerIn: parent
            theme: row.theme
            name: row.icon
            size: 16
            color: (row.selected || row.active) ? row.theme.accent : row.theme.fgMuted
        }
    }

    // The title keeps its width; the detail is cut with an ellipsis first.
    Item {
        anchors.left: well.right
        anchors.leftMargin: 8
        anchors.right: row.busy ? busyRow.left : (row.selected ? selectedMark.left : (slot.children.length > 0 ? slot.left : parent.right))
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        height: titleText.implicitHeight
        Text {
            id: titleText
            width: Math.min(implicitWidth, parent.width)
            text: row.title
            elide: Text.ElideRight
            color: row.theme.fg
            font.family: row.theme.uiFontFamily
            font.pixelSize: 11
            font.weight: row.selected ? Font.DemiBold : Font.Medium
        }
        Text {
            visible: row.lit && row.detail !== ""
            anchors.left: titleText.right
            anchors.right: parent.right
            anchors.baseline: titleText.baseline
            text: " · " + row.detail
            elide: Text.ElideRight
            color: row.theme.fgMuted
            font.family: row.theme.uiFontFamily
            font.pixelSize: 10
        }
    }

    UiIcon {
        id: selectedMark
        visible: row.selected && !row.busy
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        theme: row.theme
        name: "check"
        size: 16
        color: row.theme.accent
    }
    Row {
        id: slot
        visible: !row.busy
        anchors.right: row.selected ? selectedMark.left : parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
    }
    Row {
        id: busyRow
        visible: row.busy
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        Text {
            visible: row.busyText !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: row.busyText
            color: row.theme.fgMuted
            font.family: row.theme.uiFontFamily
            font.pixelSize: 10
            font.weight: Font.Medium
        }
        UiIcon {
            id: busySpinner
            anchors.verticalCenter: parent.verticalCenter
            theme: row.theme
            name: "progress_activity"
            size: 16
            color: row.theme.accent
            rotation: 40
            RotationAnimator on rotation {
                running: busySpinner.visible
                from: 40
                to: 400
                duration: 900
                loops: Animation.Infinite
            }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: row.clickable && !row.busy
        hoverEnabled: true
        cursorShape: (row.clickable && !row.busy) ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPositionChanged: row.pointerMoved()
        onExited: row.pointerLeft()
        onClicked: if (!row.busy) row.clicked()
    }
}
