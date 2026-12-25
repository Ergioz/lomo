// Specimen of the info-bar entry: the real component `UiInfoBar` inside a `bg` frame, showing danger, warning and accent tones with `UiButton` actions.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "bg"

    implicitWidth: 276
    implicitHeight: col.height + 12
    radius: 16
    color: theme.bg

    Column {
        id: col
        x: 6
        y: 6
        width: parent.width - 12
        spacing: 6

        UiInfoBar {
            width: parent.width
            theme: spec.theme
            icon: "delete"
            tone: "danger"
            message: "12 items in Trash"
            actionText: "Empty"
            actionDanger: true
        }
        UiInfoBar {
            width: parent.width
            theme: spec.theme
            icon: "cloud_off"
            tone: "warning"
            message: "Offline mode"
            actionText: "Retry"
        }
        UiInfoBar {
            width: parent.width
            theme: spec.theme
            icon: "info"
            tone: "accent"
            message: "Read-only folder"
        }
    }
}
