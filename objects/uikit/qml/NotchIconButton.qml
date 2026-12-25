// Quiet icon-only button shared by notch panels: migrated onto the decided `UiIconButton` (entry `icon-button`).
// Keeps the existing NotchIconButton API and maps legacy NotchGlyph names to Material Symbols until Wave 3.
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

    function mapIcon(n) {
        const m = {
            "themes": "grid_view",
            "moon": "dark_mode",
            "sliders": "tune",
            "activity": "show_chart",
            "power": "power_settings_new",
            "plus": "add",
            "globe": "public",
            "trash": "delete"
        };
        return m[n] || n;
    }

    onIconChanged: {
        const mapped = mapIcon(icon);
        if (mapped !== icon) icon = mapped;
    }

    dense: size <= 26
    width: size
    height: size
    on: toggled
    current: focused
    enabled: available
}
