// Specimen of the icon-size entry: the two sizes on the real components: the small icon (16) in a 22 well of a list row, a 26 icon tab and icon button and a 30 icon button, and the large icon (20) in a 38 icon bar of three segments.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 330
    implicitHeight: 124
    radius: 12
    color: theme.softCard

    Row {
        x: 8
        y: 8
        spacing: 6
        UiTabStrip { theme: spec.theme; tabs: [{ icon: "search", name: "Search" }, { icon: "folder", name: "Files" }]; currentIndex: 0 }
        UiIconButton { theme: spec.theme; icon: "refresh"; label: "Refresh" }
        UiIconButton { theme: spec.theme; icon: "settings"; label: "Settings"; dense: false }
    }
    UiListRow {
        x: 4
        y: 42
        width: parent.width - 8
        theme: spec.theme
        icon: "wifi"
        title: "Wi-Fi"
        clickable: false
    }
    Rectangle {
        x: 8
        y: 76
        width: 3 * 44 + 2 * 3 + 12
        height: 38
        radius: 8
        color: spec.theme.softDeep
        Row {
            anchors.centerIn: parent
            spacing: 3
            Repeater {
                model: ["skip_previous", "play_arrow", "skip_next"]
                Rectangle {
                    required property string modelData
                    width: 44
                    height: 32
                    radius: 6
                    color: modelData === "play_arrow" ? spec.theme.softAccent : "transparent"
                    UiIcon { anchors.centerIn: parent; theme: spec.theme; name: parent.modelData; size: 20; color: parent.modelData === "play_arrow" ? spec.theme.accent : spec.theme.fgMuted }
                }
            }
        }
    }
}
