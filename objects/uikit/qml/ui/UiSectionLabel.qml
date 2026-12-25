// The decided section label (entry `section-label`) as a real component: 11px semibold sentence case, no letter-spacing, `fgMuted` (`accent` for an optional page caption). Adopted 2026-12-23 (option B of the section-label prototype).
import QtQuick

Text {
    id: lbl

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property bool accent: false

    color: accent ? theme.accent : theme.fgMuted
    font.family: theme.uiFontFamily
    font.pixelSize: 11
    font.weight: Font.DemiBold
    font.letterSpacing: 0
}
