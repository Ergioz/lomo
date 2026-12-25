// Reusable notch panel header (entry `panel-header`): 42 high, 26 items, no hairline borders or gradients.
// Migrated onto the decided `UiPanelHeader` component; maps legacy NotchGlyph tab names to Material Symbols until Wave 3.
import QtQuick
import "ui"

Item {
    id: wrap

    property var theme
    property string title: ""
    property string subtitle: ""
    property bool showBack: false
    property bool showClose: true
    property var tabIcons: []
    property var tabLabels: []
    property int currentIndex: 0

    signal backClicked()
    signal closeClicked()
    signal tabSelected(int index)

    implicitHeight: inner.implicitHeight
    height: inner.height

    UiPanelHeader {
        id: inner
        width: wrap.width
        theme: wrap.theme
        title: wrap.title
        subtitle: wrap.subtitle
        showBack: wrap.showBack
        showClose: wrap.showClose
        tabIcons: wrap.tabIcons || []
        tabLabels: wrap.tabLabels
        currentIndex: wrap.currentIndex
        onBackClicked: wrap.backClicked()
        onCloseClicked: wrap.closeClicked()
        onTabSelected: idx => wrap.tabSelected(idx)
    }
}
