// The chrome of a page on the `surfaces` structure: the one card, its header and, for main pages, the rail. The panel declares it before its column and puts the body at `contentX`, `contentY`, `contentWidth`; groups in the body are `UiSection`s.
import QtQuick

Rectangle {
    id: page

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string title: ""
    property string subtitle: ""
    property bool showBack: false
    // Main tabs as { icon, name }; empty on a sub-page, which has no rail.
    property var railItems: []
    property int currentIndex: 0
    property real bodyHeight: 0

    readonly property bool hasRail: railItems.length > 0
    readonly property real contentX: hasRail ? 38 : 6
    readonly property real contentY: 6 + header.height
    readonly property real contentWidth: width - contentX - 6

    signal backClicked()
    signal closeClicked()
    signal tabSelected(int index)

    height: contentY + bodyHeight + 6
    radius: 12
    color: theme.softCard

    // Rail and header are siblings of the card, not children: a shown tooltip raises the z of all its ancestors, and a raised card would paint its fill over the body the panel lays on it. So the card must sit in a plain Item, not a positioner.
    UiRail {
        parent: page.parent
        visible: page.visible && page.hasRail
        x: page.x + 6
        y: page.y + 8
        theme: page.theme
        items: page.railItems
        currentIndex: page.currentIndex
        onSelected: index => page.tabSelected(index)
    }

    UiPanelHeader {
        id: header
        parent: page.parent
        visible: page.visible
        x: page.x + page.contentX
        y: page.y + 6
        width: page.contentWidth
        theme: page.theme
        title: page.title
        subtitle: page.subtitle
        showBack: page.showBack
        onBackClicked: page.backClicked()
        onCloseClicked: page.closeClicked()
    }
}
