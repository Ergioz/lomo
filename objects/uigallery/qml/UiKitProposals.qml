// UI kit › Open issues page: proposals still waiting for a decision, shown as
// real QML on the notch surface. Delete a proposal once one option is picked.
// All data below is sample data.
import QtQuick
import Quickshell

Flickable {
    id: flick
    contentHeight: page.height + 60
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    // `LOMO_GALLERY_SCROLL=<px>` opens the page scrolled down, so a capture can reach a proposal below the fold.
    Component.onCompleted: contentY = Number(Quickshell.env("LOMO_GALLERY_SCROLL")) || 0

    Column {
        id: page
        x: 20
        y: 10
        spacing: 34

        // One proposal = title, explanation, one wide dark surface. Add one
        // with `Issue { title: ...; text: ...; sample: cSample }` and a
        // `Component { id: cSample; Item { property var theme; ... } }`.
        component Issue: Column {
            id: iss
            property string title: ""
            property string text: ""
            property Component sample: null
            spacing: 6
            width: 860

            Text {
                text: iss.title
                color: UiKitState.chrome.fg
                font.pixelSize: 16
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                text: iss.text
                color: UiKitState.chrome.fgMuted
                font.pixelSize: 12
                wrapMode: Text.WordWrap
            }
            UiKitSurface {
                source: UiKitState.activeSrc
                innerWidth: 816
                sample: iss.sample
            }
        }

        Issue {
            title: "Menus: context menus, button menus, right click (round 1 decided, round 2: behaviour)"
            text: "Round 1 picked: grouped rows (icon wells, keycaps, captions), accent hover, a soft danger row at the bottom, flat like the rest of the kit (no outline, no shadow). Shown: the menu with a submenu, and a long menu that is capped to the window and scrolls, with a fade and a chevron on each cut edge. Open for round 2: keyboard, submenu delay, mnemonics, motion, a menu that opens from a button."
            sample: cMenus
        }

        Component {
            id: cMenus
            Column {
                property var theme
                spacing: 14
                UiKitMenuMock { theme: parent.theme }
                UiKitMenuMock { theme: parent.theme; long: true }
            }
        }

        Issue {
            title: "LibreWolf, layout C: where the buttons go"
            text: "Layout C chosen. The toolbar is gone, so its buttons split by how often they are used. Always in the rail (bottom): downloads, extensions, menu. On demand, from the top edge or Ctrl+L: back, forward, reload, the URL, the bookmark star. Sidebar: two views behind two header tab buttons, Tabs and Bookmarks (the native Bookmarks panel, restyled as rows). From the top: rail at rest, the bar from the top edge, the sidebar open on Bookmarks."
            sample: cLayoutC
        }

        Component {
            id: cLayoutC
            Column {
                property var theme
                spacing: 14
                UiKitBrowserMock { theme: parent.theme; layout: "spotlight"; actions: true }
                UiKitBrowserMock { theme: parent.theme; layout: "spotlight"; actions: true; reveal: true }
                UiKitBrowserMock { theme: parent.theme; layout: "spotlight"; actions: true; openRail: true; railView: "bookmarks" }
            }
        }

    }
}
