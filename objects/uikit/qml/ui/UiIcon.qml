// The decided icon style (entry `icon-style`) as a real component: a Material Symbols Rounded glyph from the system font, outlined (fill 0), weight 300, the optical size following the icon size (20 to 48) and the grade following the polarity (-25 on dark to cut the glare, 0 on light). `name` is the font's ligature name (home, settings, delete, folder...). The colour and the size are the owner's.
import QtQuick

Text {
    id: icon

    // A NotchTheme, for the polarity.
    property var theme
    // The Material Symbols ligature name.
    property string name: ""
    property int size: 16

    text: name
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
