// A section cut into a page card (entry `surfaces`): `sectionFill`, radius 6. Controls inside it read `uiSection` for their fill. `squareStart` squares the corner under a first folder tab.
import QtQuick

Rectangle {
    id: section

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property bool squareStart: false
    readonly property bool uiSection: true

    radius: 6
    color: theme.sectionFill

    Rectangle {
        visible: section.squareStart
        width: 12
        height: 12
        color: section.color
    }
}
