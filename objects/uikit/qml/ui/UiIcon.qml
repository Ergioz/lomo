// The decided icon style (entry `icon-style`) as a real component: a Material Symbols Rounded glyph from the system font, outlined (fill 0), weight 300, the optical size following the icon size (20 to 48) and the grade following the polarity (-25 on dark to cut the glare, 0 on light). `name` is the font's ligature name (home, settings, delete, folder...). The colour and the size are the owner's.
import QtQuick

Text {
    id: icon

    // A NotchTheme, for the polarity.
    property var theme
    // The Material Symbols ligature name.
    property string name: ""
    property int size: 16

    // Names of the retired `NotchGlyph` set that callers still pass, until they are renamed.
    readonly property var legacyNames: ({
        "activity": "show_chart",
        "grid": "grid_view",
        "clock": "schedule",
        "globe": "public",
        "moon": "dark_mode",
        "play": "play_arrow",
        "plus": "add",
        "power": "power_settings_new",
        "sliders": "tune",
        "sun": "light_mode",
        "suspend": "bedtime",
        "themes": "grid_view",
        "trash": "delete"
    })

    text: legacyNames[name] || name
    // An unknown name has no ligature and prints as a word; the gallery fails on this line.
    onContentWidthChanged: if (name !== "" && contentWidth > size * 1.6)
        console.warn("UIKIT-ICON-UNKNOWN: " + name)
    font.family: "Material Symbols Rounded"
    font.pixelSize: size
    font.variableAxes: ({
        "wght": 300,
        "opsz": Math.max(20, Math.min(48, size)),
        "GRAD": (icon.theme && !icon.theme.isLight) ? -25 : 0,
        "FILL": 0
    })
    // The glyph box is square.
    width: size
    height: size
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
}
