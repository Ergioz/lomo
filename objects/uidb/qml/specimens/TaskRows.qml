// Specimen of the task-row entry: `UiTaskRow` overdue, without a date, done, and reached with the keys.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 292
    implicitHeight: col.implicitHeight + 16

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Column {
            id: col
            x: 8
            y: 8
            width: parent.width - 16

            UiTaskRow { width: parent.width; theme: root.theme; title: "Send the invoice"; due: "12 Dec"; overdue: true; onToggled: done = !done }
            UiTaskRow { width: parent.width; theme: root.theme; title: "Water the plants"; onToggled: done = !done }
            UiTaskRow { width: parent.width; theme: root.theme; title: "Book the train"; due: "3 Jan"; done: true; onToggled: done = !done }
            UiTaskRow { width: parent.width; theme: root.theme; title: "Call the bank"; due: "8 Jan"; keyboardFocused: true; onToggled: done = !done }
        }
    }
}
