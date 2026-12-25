// Specimen of the button entry: the real component `UiButton`, the neutral secondary (the second one the current item), a button with an icon (Scan), a main action (accent label), busy (spinner replacing content at full opacity), disabled, and the two heights (26 dense, 30).
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 330
    implicitHeight: col.height + 12
    radius: 12
    color: theme.softCard

    Column {
        id: col
        x: 6
        y: 6
        width: parent.width - 12
        spacing: 6
        Row {
            x: 6
            spacing: 6
            UiButton { theme: spec.theme; text: "Trust" }
            UiButton { theme: spec.theme; text: "Block"; current: true }
            UiButton { theme: spec.theme; text: "Forget"; danger: true }
            UiButton { theme: spec.theme; text: "Forget?"; danger: true; armed: true }
        }
        Row {
            x: 6
            spacing: 6
            UiButton { theme: spec.theme; text: "Scan"; icon: "refresh"; dense: false }
            UiButton { theme: spec.theme; text: "Cancel"; dense: false }
            UiButton { theme: spec.theme; text: "Save"; main: true; dense: false }
            UiButton { theme: spec.theme; text: "Save"; main: true; dense: false; busy: true }
            UiButton { theme: spec.theme; text: "Remove"; dense: false; enabled: false }
        }
    }
}
