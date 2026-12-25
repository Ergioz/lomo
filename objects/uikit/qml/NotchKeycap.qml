// Shared keyboard keycap badge for notch panels and hint footers.
// Visual variants:
//   - default:  subtle tinted keycap on dark/light card surfaces
//   - onAccent: darkened translucent keycap on accent-filled primary buttons
//   - onDark:   dark translucent keycap overlaid on wallpaper photography
import QtQuick

Rectangle {
    id: root

    required property var theme
    property string label: ""
    property bool onAccent: false
    property bool onDark: false
    property bool compact: false
    // Normalize symbols that lack a crisp glyph in Google Sans Flex.
    readonly property string displayLabel: label === "\u238b" ? "Esc" : label

    implicitWidth: Math.max(implicitHeight, kTxt.implicitWidth + (compact ? 8 : 10))
    implicitHeight: compact ? 16 : 18
    radius: compact ? 5 : 6
    color: onDark ? Qt.rgba(0, 0, 0, 0.56)
        : onAccent ? Qt.rgba(0, 0, 0, 0.16)
        : theme.softDeep
    border.width: onAccent ? 0 : 1
    border.color: onDark ? Qt.rgba(1, 1, 1, 0.16) : theme.softBorder

    Text {
        id: kTxt
        anchors.centerIn: parent
        text: root.displayLabel
        color: root.onDark ? Qt.rgba(1, 1, 1, 0.92)
            : root.onAccent ? root.theme.accentFg
            : root.theme.fgMuted
        font.family: root.theme.uiFontFamily
        font.pixelSize: NotchMetrics.fontMicro
        font.weight: Font.Bold
        font.letterSpacing: 0.3
    }
}
