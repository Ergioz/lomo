// Specimen of the panel-header entry: the real `UiPanelHeader` showing both top-level (icon tabs + minimize) and drill-down (back button).
import QtQuick
import "../../../uikit/qml/ui"

Rectangle {
    id: spec

    property var theme
    property string ground: "bg"

    implicitWidth: 360
    implicitHeight: col.height + 24
    radius: 24
    color: theme.bg

    Column {
        id: col
        x: 12
        y: 12
        width: parent.width - 24
        spacing: 8

        UiPanelHeader {
            width: col.width
            theme: spec.theme
            title: "Battery"
            subtitle: "82% · Discharging"
            tabIcons: ["tune", "show_chart", "power_settings_new"]
            currentIndex: 0
        }
        Rectangle { width: col.width; height: 1; color: spec.theme.softBorder }
        UiPanelHeader {
            width: col.width
            theme: spec.theme
            showBack: true
            title: "Wi-Fi"
            subtitle: "Home 5G · Connected"
        }
    }
}
