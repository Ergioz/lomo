// Quiet icon-only button shared by notch panels: migrated onto the decided `UiIconButton` (entry `icon-button`).
// Keeps the existing NotchIconButton API; `UiIcon` translates the legacy NotchGlyph names.
import QtQuick
import "ui"

UiIconButton {
    id: btn

    property string _rawIcon: ""
    property alias iconName: btn.icon
    property real size: 30
    property bool emphasis: false
    property bool toggled: false
    property bool focused: false
    property bool available: true
    readonly property bool hovered: current

    dense: size <= 26
    width: size
    height: size
    on: toggled
    current: focused
    enabled: available
}
