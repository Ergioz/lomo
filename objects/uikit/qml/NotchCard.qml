// Shared L1 card: 12px radius (notch concentric root 24 - margin 12), flat `cardFill` (= `softCard`), no outline.
// Sized by its owner (`height` from the content, width = the parent's by
// default), so panels stop repeating the same few lines.
import QtQuick

Rectangle {
    required property var theme

    width: parent ? parent.width : 300
    radius: 12
    color: theme.cardFill
}
