// Muted explanatory text under a sample in the UI kit gallery.
import QtQuick

Text {
    required property var theme

    color: theme.fgMuted
    font.family: theme.uiFontFamily
    font.pixelSize: 10
    font.weight: Font.Medium
    wrapMode: Text.WordWrap
}
