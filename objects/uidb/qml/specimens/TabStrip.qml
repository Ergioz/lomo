// Specimen of the tab entry: the real component `UiTabStrip` in window header strips (42 high): fixed text tabs with the first selected and the second the current item; icon tabs; and closable tabs that do not fit, scrolled, with the fade and the new-tab button.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 360
    implicitHeight: col.height + 16
    radius: 16
    color: theme.softCard

    Column {
        id: col
        x: 8
        y: 8
        spacing: 8
        width: parent.width - 16

        UiTabStrip {
            theme: spec.theme
            tabs: ["Home", "Projects", "Notes", { title: "Archive", disabled: true }]
            currentIndex: 0
            hotIndex: 1
        }
        UiTabStrip {
            theme: spec.theme
            tabs: [
                { icon: "folder", name: "Files" },
                { icon: "search", name: "Search" },
                { icon: "bookmark", name: "Bookmarks" },
                { icon: "settings", name: "Settings" }
            ]
            currentIndex: 1
            hotIndex: 2
        }
        UiTabStrip {
            width: parent.width
            theme: spec.theme
            showNewTab: true
            tabs: [
                { title: "Inbox", closable: true },
                { title: "Meeting notes", closable: true },
                { title: "Roadmap 2027", closable: true },
                { title: "Reading list", closable: true },
                { title: "Scratch", closable: true },
                { title: "Journal", closable: true }
            ]
            currentIndex: 2
        }
    }
}
