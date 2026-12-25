// UI kit › Open issues: a mock of the LibreWolf window in the kit (window body, two L1 blocks, a toolbar variant, bookmarks).
// Sample data only; it exists to choose a layout by looking, before the browser's stylesheets are written (.scratch/librewolf/).
import QtQuick
import "../../notch/qml"
import "../../uikit/qml"

Rectangle {
    id: win

    required property var theme
    // "toolbar": one row with a URL well; "hang": the URL hangs from the top edge like the notch; "spotlight": no bar, a field on demand.
    property string layout: "toolbar"
    // "none", "edge" (a bar that comes from the top edge) or "sidebar" (a section in the opened sidebar).
    property string bookmarks: "none"
    // The sidebar: closed to an icon rail, or open; `railView` is the list it shows (`tabs` or `bookmarks`).
    property bool openRail: false
    property string railView: bookmarks === "sidebar" ? "bookmarks" : "tabs"
    property bool railOpen: openRail || bookmarks === "sidebar"
    // Toolbar actions moved into the rail (download, extensions, menu) and the bar that comes from the top edge (layout "spotlight").
    property bool actions: false
    property bool reveal: false

    // The window tones, the same recipe as `notch_vars` (window = notch surface moved 16% toward the text).
    readonly property color windowTone: theme.mixColors(theme.bg, theme.fg, 0.16)
    readonly property color blockTone: theme.mixColors(windowTone, theme.fg, 0.06)
    readonly property color cardTone: theme.mixColors(windowTone, theme.fg, 0.12)
    readonly property color wellTone: theme.mixColors(blockTone, theme.bg, 0.22)
    readonly property real gap: 10
    readonly property real barH: layout === "toolbar" ? 44 : 0
    readonly property real railW: railOpen ? 220 : 52

    implicitHeight: 270
    width: 816
    height: implicitHeight
    radius: 12
    color: windowTone

    // The URL as a well: L2, radius 10, no outline.
    component UrlWell: Rectangle {
        property string text: "example.org/docs"
        property string icon: "lock"
        height: 32
        radius: 10
        color: win.wellTone

        NotchGlyph {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            name: parent.icon
            size: NotchMetrics.iconSmall
            color: win.theme.fgMuted
        }
        Text {
            x: 32
            anchors.verticalCenter: parent.verticalCenter
            text: parent.text
            color: win.theme.fg
            font.family: win.theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontField
        }
    }

    // Top bar, layout "toolbar": navigation left, the URL well centred (560 max), actions right.
    Item {
        visible: win.layout === "toolbar"
        x: win.gap
        width: parent.width - 2 * win.gap
        height: win.barH

        Row {
            anchors.verticalCenter: parent.verticalCenter
            NotchIconButton { theme: win.theme; icon: "arrow_back" }
            NotchIconButton { theme: win.theme; icon: "arrow_forward" }
            NotchIconButton { theme: win.theme; icon: "refresh" }
        }
        UrlWell {
            anchors.centerIn: parent
            width: Math.min(560, parent.width - 340)
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            NotchIconButton { theme: win.theme; icon: "download" }
            NotchIconButton { theme: win.theme; icon: "extension" }
            NotchIconButton { theme: win.theme; icon: "menu" }
        }
    }

    // The page block (L1).
    Rectangle {
        id: page
        x: win.gap
        y: win.barH + (win.layout === "toolbar" ? 0 : win.gap)
        width: parent.width - 3 * win.gap - win.railW
        height: parent.height - y - win.gap
        radius: 16
        color: win.blockTone
        clip: true

        Text {
            anchors.centerIn: parent
            text: "page"
            color: win.theme.fgMuted
            font.family: win.theme.uiFontFamily
            font.pixelSize: NotchMetrics.fontBody
        }

        // Bookmarks from the top edge: a hanging strip of chips over the page, only while the pointer is at the edge.
        Rectangle {
            visible: win.bookmarks === "edge"
            anchors.horizontalCenter: parent.horizontalCenter
            y: 0
            width: chips.implicitWidth + 24
            height: 38
            radius: 16
            color: win.cardTone

            Row {
                id: chips
                anchors.centerIn: parent
                spacing: 4
                Repeater {
                    model: ["Docs", "Mail", "Nix", "Maps", "Video", "Notes"]
                    NotchPill {
                        required property string modelData
                        theme: win.theme
                        label: modelData
                        icon: "bookmark"
                        inCard: true
                    }
                }
            }
        }

        // Layout "spotlight": the field opens over the page (Ctrl+L, or the top edge).
        Rectangle {
            visible: win.layout === "spotlight" && !win.actions
            anchors.horizontalCenter: parent.horizontalCenter
            y: 36
            width: 480
            height: 56
            radius: 14
            color: win.cardTone

            UrlWell {
                anchors.centerIn: parent
                width: parent.width - 24
                text: "Search or enter address"
                icon: "search"
            }
        }
    }

    // Layout "hang": the URL hangs from the top edge of the window like the notch hangs from the screen's.
    NotchHang {
        visible: win.layout === "hang"
        theme: win.theme
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0

        NotchIconButton { theme: win.theme; icon: "arrow_back"; size: 26 }
        NotchIconButton { theme: win.theme; icon: "arrow_forward"; size: 26 }
        Item {
            width: 260
            height: 26
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "example.org/docs"
                color: win.theme.fg
                font.family: win.theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontBody
            }
        }
        NotchIconButton { theme: win.theme; icon: "refresh"; size: 26 }
    }

    // Layout "spotlight", the bar that comes from the top edge: navigation, the URL well and the page actions, over the page.
    Rectangle {
        visible: win.reveal
        x: page.x + (page.width - width) / 2
        y: page.y + 0
        width: 600
        height: 44
        radius: 16
        color: win.cardTone

        Row {
            x: 8
            anchors.verticalCenter: parent.verticalCenter
            NotchIconButton { theme: win.theme; icon: "arrow_back" }
            NotchIconButton { theme: win.theme; icon: "arrow_forward" }
            NotchIconButton { theme: win.theme; icon: "refresh" }
        }
        UrlWell {
            x: 112
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 112 - 48
        }
        NotchIconButton {
            x: parent.width - width - 8
            anchors.verticalCenter: parent.verticalCenter
            theme: win.theme
            icon: "star"
        }
    }

    // The sidebar block (L1): an icon rail that opens over the page.
    Rectangle {
        id: rail
        x: parent.width - win.gap - width
        y: page.y
        width: win.railW
        height: page.height
        radius: 16
        color: win.blockTone
        clip: true

        Column {
            id: railTop
            x: win.railOpen ? 8 : 6
            y: 8
            width: parent.width - 2 * x
            spacing: 4

            // Opened with actions: the two views of the sidebar as header tab buttons.
            Row {
                visible: win.actions && win.railOpen
                spacing: 4
                Repeater {
                    model: [{ icon: "globe", view: "tabs" }, { icon: "bookmark", view: "bookmarks" }]
                    Rectangle {
                        required property var modelData
                        readonly property bool on: win.railView === modelData.view
                        width: 30
                        height: 30
                        radius: 10
                        color: on ? win.theme.mixColors(win.blockTone, win.theme.accent, 0.16) : "transparent"

                        NotchGlyph {
                            anchors.centerIn: parent
                            name: parent.modelData.icon
                            size: 15
                            color: parent.on ? win.theme.accent : win.theme.fgMuted
                        }
                        Rectangle {
                            visible: parent.on
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: parent.height - 5
                            width: 10
                            height: 2
                            radius: 1
                            color: win.theme.accent
                        }
                    }
                }
            }

            // Tabs: the active one is a block-accent row.
            Repeater {
                model: win.railView === "tabs" ? [{ icon: "globe", title: "Docs", active: true }, { icon: "globe", title: "Mail", active: false }] : []
                Rectangle {
                    required property var modelData
                    width: parent.width
                    height: 36
                    radius: 10
                    color: modelData.active ? win.theme.mixColors(win.blockTone, win.theme.accent, 0.16) : "transparent"

                    NotchGlyph {
                        x: win.railOpen ? 10 : (parent.width - width) / 2
                        anchors.verticalCenter: parent.verticalCenter
                        name: modelData.icon
                        size: NotchMetrics.iconMedium
                        color: modelData.active ? win.theme.accent : win.theme.fgMuted
                    }
                    Text {
                        visible: win.railOpen
                        x: 36
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.title
                        color: modelData.active ? win.theme.accent : win.theme.fg
                        font.family: win.theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                    }
                }
            }

            // Bookmarks, listed as rows in the style of layout A's section.
            NotchSectionLabel {
                visible: win.railView === "bookmarks" && win.railOpen
                theme: win.theme
                text: "Bookmarks"
            }
            Repeater {
                model: win.railView === "bookmarks" && win.railOpen ? ["Docs", "Mail", "Nix", "Maps"] : []
                Item {
                    required property string modelData
                    width: parent.width
                    height: 30

                    NotchGlyph {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        name: "bookmark"
                        size: NotchMetrics.iconSmall
                        color: win.theme.fgMuted
                    }
                    Text {
                        x: 36
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData
                        color: win.theme.fg
                        font.family: win.theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                    }
                }
            }
        }

        // The actions that used to sit in the toolbar, kept in the rail: a column of icon buttons at the bottom.
        Column {
            visible: win.actions
            x: (parent.width - width) / 2
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 8
            spacing: 2
            NotchIconButton { theme: win.theme; icon: "download" }
            NotchIconButton { theme: win.theme; icon: "extension" }
            NotchIconButton { theme: win.theme; icon: "menu" }
        }
    }
}
