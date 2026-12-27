// The decided task row (entry `task-row`) as a real component: 38 high, a 16px checkbox box, the title over its due date, a delete button shown on hover or keys. A click toggles; the owner holds the task.
import QtQuick

Item {
    id: row

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string title: ""
    // The date as text ("12 Dec"); "" for a task without one.
    property string due: ""
    property bool overdue: false
    property bool done: false
    property bool keyboardFocused: false

    signal toggled()
    signal removed()

    readonly property bool hot: keyboardFocused || area.containsMouse || trash.hot
    readonly property bool uiCurrent: hot

    implicitWidth: 280
    implicitHeight: 38
    height: 38
    scale: area.pressed ? 0.98 : 1.0
    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

    Rectangle {
        anchors.fill: parent
        radius: 4
        color: row.hot ? row.theme.currentFill(row) : "transparent"
    }
    Rectangle {
        anchors.fill: parent
        radius: 4
        visible: area.pressed
        color: Qt.rgba(row.theme.fg.r, row.theme.fg.g, row.theme.fg.b, 0.10)
    }
    Rectangle {
        visible: row.keyboardFocused
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 18
        radius: 1
        color: row.theme.accent
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.toggled()
    }
    Rectangle {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 16
        height: 16
        radius: 4
        color: row.done ? row.theme.softAccent : row.theme.softIconWell
        UiIcon {
            visible: row.done
            anchors.centerIn: parent
            theme: row.theme
            name: "check"
            size: 10
            color: row.theme.accent
        }
    }
    Column {
        x: 32
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - 34
        Text {
            width: parent.width
            text: row.title
            elide: Text.ElideRight
            color: row.done ? row.theme.fgMuted : row.theme.fg
            font.family: row.theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.Medium
            font.strikeout: row.done
        }
        Text {
            visible: row.due !== ""
            text: "Due " + row.due
            color: row.overdue && !row.done ? row.theme.danger : row.theme.fgMuted
            font.family: row.theme.uiFontFamily
            font.pixelSize: 10
        }
    }
    UiIconButton {
        id: trash
        visible: row.hot
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        theme: row.theme
        icon: "delete"
        label: "Delete task"
        tone: "danger"
        onClicked: row.removed()
    }
}
