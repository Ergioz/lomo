// Specimen of the icon-button entry: the real component `UiIconButton`: a header strip (the third the current item, the last disabled, add with the accent tone), the two sizes (26 dense, 30), a service row with the accent, danger and success tones (the danger one armed), and one at the right of a list row.
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "softCard"

    implicitWidth: 330
    implicitHeight: 160
    radius: 12
    color: theme.softCard

    Row {
        x: 8
        y: 8
        spacing: 4
        UiIconButton { theme: spec.theme; icon: "menu"; label: "Sidebar"; on: true }
        UiIconButton { theme: spec.theme; icon: "add"; label: "Add"; tone: "accent" }
        UiIconButton { theme: spec.theme; icon: "search"; label: "Search"; current: true }
        UiIconButton { theme: spec.theme; icon: "settings"; label: "Settings" }
        UiIconButton { theme: spec.theme; icon: "delete"; label: "Remove"; enabled: false }
        UiIconButton { theme: spec.theme; icon: "refresh"; label: "Refresh"; dense: false }
        UiIconButton { theme: spec.theme; icon: "add"; label: "Add"; dense: false; tone: "accent" }
    }
    UiListRow {
        x: 4
        y: 46
        width: parent.width - 8
        theme: spec.theme
        icon: "dns"
        title: "nginx.service"
        clickable: false
        Row {
            spacing: 4
            UiIconButton { theme: spec.theme; icon: "refresh"; label: "Restart"; tone: "accent" }
            UiIconButton { theme: spec.theme; icon: "stop"; label: "Stop"; tone: "danger"; armed: true }
            UiIconButton { theme: spec.theme; icon: "play_arrow"; label: "Start"; tone: "success" }
        }
    }
    UiListRow {
        x: 4
        y: 80
        width: parent.width - 8
        theme: spec.theme
        icon: "router"
        title: "Work network"
        clickable: false
        UiNotice { theme: spec.theme; text: "Saved" }
        UiIconButton { theme: spec.theme; icon: "wifi"; label: "Radio"; on: true }
        UiIconButton { theme: spec.theme; icon: "more_horiz"; label: "More" }
    }
}
