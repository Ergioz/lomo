// Specimen of the tooltip entry: the real component `UiTooltip` on a card, as a plain label (the one the tab strip shows below the hovered icon tab) and with a key combination.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 330
    implicitHeight: 112
    radius: 12
    color: theme.softCard

    UiTabStrip {
        x: 12
        y: 12
        theme: spec.theme
        tabs: [{ icon: "folder", name: "Files" }, { icon: "search", name: "Search" }, { icon: "bookmark", name: "Bookmarks" }]
        currentIndex: 0
        hotIndex: 1
    }
    UiTooltip { x: 12; y: 76; theme: spec.theme; label: "Fullscreen"; keys: "Mod Shift F" }
}
