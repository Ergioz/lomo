// Specimen of the section-label entry: the real component `UiSectionLabel` above two real `UiListRow` groups inside a `softCard`.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 264
    implicitHeight: col.height + 24
    radius: 16
    color: theme.softCard

    Column {
        id: col
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 12

        Column {
            width: parent.width
            spacing: 4
            UiSectionLabel { x: 6; theme: spec.theme; text: "Places" }
            UiListRow { width: parent.width; theme: spec.theme; icon: "home"; title: "Home" }
            UiListRow { width: parent.width; theme: spec.theme; icon: "description"; title: "Documents" }
        }

        Column {
            width: parent.width
            spacing: 4
            UiSectionLabel { x: 6; theme: spec.theme; text: "Devices" }
            UiListRow { width: parent.width; theme: spec.theme; icon: "usb"; title: "USB Drive" }
        }
    }
}
