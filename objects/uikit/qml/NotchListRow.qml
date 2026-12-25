// Shared list row: migrated onto the decided `UiListRow` component (entry `list-row`: 30 high, 22 well, one line, left 2px accent line, busy trailing spinner).
// Keeps the existing NotchListRow API (wellSize, active, clickable, focused, trailing, clicked).
import QtQuick
import "ui"

UiListRow {
    property int wellSize: 22
    property bool focused: false

    current: focused
}
