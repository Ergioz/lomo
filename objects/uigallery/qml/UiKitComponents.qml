// UI kit › Components page: the shared Notch* widgets by category, one under
// the other in a centred column. The side menu opens like an accordion: pick a
// category to load it (only the selected category exists), then a component to
// scroll to it. Add a component to the category file that fits (or a new
// category here), with a Specimen and its row in docs/notch-ui-kit.md.
import QtQuick

Item {
    id: page

    readonly property var categories: [
        { title: "Foundations", source: "UiKitComponentsFoundations.qml" },
        { title: "Controls", source: "UiKitComponentsControls.qml" },
        { title: "Data and media", source: "UiKitComponentsData.qml" }
    ]

    // Titles of the loaded category's specimens, for the side menu.
    property var titles: []
    property int pendingScroll: -1

    function scrollTo(k) {
        const spec = loader.item ? loader.item.children[k] : null;
        if (spec) flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, loader.y + loader.item.y + spec.y - 6));
    }

    UiKitSidebar {
        id: side
        x: 20
        height: parent.height
        open: UiKitState.sidebarOpen
        groups: page.categories.map((c, i) => ({ title: c.title, items: i === UiKitState.category ? page.titles.map(t => ({ title: t })) : [] }))
        currentGroup: UiKitState.category
        currentItem: -1
        onGroupClicked: g => {
            if (g !== UiKitState.category) {
                page.titles = [];
                UiKitState.category = g;
                flick.contentY = 0;
            }
        }
        onItemClicked: (g, k) => page.scrollTo(k)
    }

    Flickable {
        id: flick
        x: side.x + side.width + 10
        width: parent.width - x - 20
        height: parent.height
        contentHeight: loader.height + 60
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Loader {
            id: loader
            y: 10
            width: flick.width
            source: page.categories[UiKitState.category].source
            onLoaded: {
                item.x = Qt.binding(() => Math.max(0, (loader.width - item.width) / 2));
                loader.height = Qt.binding(() => item.height);
                page.titles = item.children.filter(c => c.title !== undefined).map(c => c.title);
                flick.contentY = 0;
            }
        }
    }
}
