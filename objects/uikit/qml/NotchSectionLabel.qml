// Shared section label (entry `section-label`): 11px semibold sentence case,
// `fgMuted` by default (`accent` for the one caption that names the page), no tracking.
import QtQuick

Text {
    required property var theme

    color: theme.fgMuted
    font.family: theme.uiFontFamily
    font.pixelSize: 11
    font.weight: Font.DemiBold
}
