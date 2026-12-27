// Specimen of the menu entry: the real component `UiMenu` with two captioned groups, a row current by the keys, a submenu row, key caps, a disabled row and the danger row.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: menu.implicitWidth
    implicitHeight: menu.implicitHeight

    UiMenu {
        id: menu
        theme: spec.theme
        currentIndex: 2
        keys: true
        rows: [
            { caption: "LINK" },
            { icon: "tab", title: "Open Link in New Tab" },
            { icon: "open_in_new", title: "Open Link in New Window" },
            { icon: "library_add", title: "Open in Container Tab", more: true },
            { gap: true },
            { caption: "PAGE" },
            { icon: "bookmark_add", title: "Bookmark Link", key: "B" },
            { icon: "link", title: "Copy Link" },
            { icon: "link_off", title: "Copy Clean Link", disabled: true },
            { gap: true },
            { icon: "close", title: "Close Tab", danger: true }
        ]
    }
}
