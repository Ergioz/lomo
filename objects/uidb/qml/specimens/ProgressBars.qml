// Specimen for the adopted inline linear progress bar (entry `progress-bar`): 29% accent, 74% warning, 90% danger, and non-semantic battery charge.
import QtQuick
import "../../../uikit/qml/ui"

Item {
    id: root

    property var theme
    property string ground: "softCard"

    implicitWidth: 320
    implicitHeight: 96

    Column {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 12

        Column {
            width: parent.width
            spacing: 4
            Text { text: "29% (accent)"; color: root.theme.fgMuted; font.family: root.theme.uiFontFamily; font.pixelSize: 10 }
            UiProgressBar { width: parent.width; theme: root.theme; percent: 29 }
        }
        Column {
            width: parent.width
            spacing: 4
            Text { text: "74% (warning)"; color: root.theme.fgMuted; font.family: root.theme.uiFontFamily; font.pixelSize: 10 }
            UiProgressBar { width: parent.width; theme: root.theme; percent: 74 }
        }
        Column {
            width: parent.width
            spacing: 4
            Text { text: "90% (danger)"; color: root.theme.fgMuted; font.family: root.theme.uiFontFamily; font.pixelSize: 10 }
            UiProgressBar { width: parent.width; theme: root.theme; percent: 90 }
        }
    }
}
