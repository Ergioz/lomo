// Specimen of the session-dots entry: `UiSessionDots` with a session running, between two sessions, and a cycle completed.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root
    property var theme
    property string ground: "softCard"

    implicitWidth: 292
    implicitHeight: col.implicitHeight + 24

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.theme.softCard

        Column {
            id: col
            x: 12
            y: 12
            spacing: 12

            UiSessionDots { theme: root.theme; done: 1; running: true }
            UiSessionDots { theme: root.theme; done: 2 }
            UiSessionDots { theme: root.theme; done: 4 }
        }
    }
}
