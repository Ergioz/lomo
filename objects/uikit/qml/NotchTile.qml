// Toggle tile: migrated onto the decided `UiTile` component (entry `tile`: 38 high one-line, radius 12, 22 well in softAccentFill).
// Keeps the existing NotchTile API (statusText, available, kbdFocused, toggled, drilldownClicked).
import QtQuick
import "ui"

UiTile {
    id: btile

    property string statusText: ""
    property bool available: true
    property bool kbdFocused: false
    signal drilldownClicked()

    width: (parent.width - 6) / 2
    status: statusText
    enabled: available
    current: kbdFocused
    drillable: true
    onDrilldown: drilldownClicked()
}
