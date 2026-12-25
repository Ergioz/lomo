// Specimen of the icon-style entry: the real component `UiIcon` (Material Symbols Rounded, outlined, weight 300) for fourteen icons, at 14 and at 24.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    readonly property var names: ["settings", "delete", "search", "refresh", "lock", "folder", "image", "music_note", "download", "cloud", "history", "terminal", "bookmark", "star"]
    implicitWidth: 14 * 30 + 12
    implicitHeight: col.height + 12
    radius: 12
    color: theme.softCard

    Column {
        id: col
        x: 6
        y: 6
        spacing: 6
        Row {
            Repeater { model: spec.names; Item { required property var modelData; width: 30; height: 22; UiIcon { anchors.centerIn: parent; theme: spec.theme; name: modelData; size: 14; color: spec.theme.fg } } }
        }
        Row {
            Repeater { model: spec.names; Item { required property var modelData; width: 30; height: 32; UiIcon { anchors.centerIn: parent; theme: spec.theme; name: modelData; size: 24; color: spec.theme.fg } } }
        }
    }
}
