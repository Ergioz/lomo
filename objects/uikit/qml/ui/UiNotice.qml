// The decided notice (entry `notice`) as a real component: a state shown at the right of a row, not clickable, with no capsule: a 6px dot in the tone of the state and the word in the muted colour. The word always says the state; the dot only reinforces it.
import QtQuick

Row {
    id: notice

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string text: ""
    // "neutral" (the muted colour), "success", "warning" or "danger".
    property string tone: "neutral"

    spacing: 6
    readonly property color toneColor: tone === "success" ? theme.success
        : tone === "warning" ? theme.warning
        : tone === "danger" ? theme.danger
        : theme.fgMuted

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: 6
        radius: 3
        color: notice.toneColor
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: notice.text
        color: notice.theme.fgMuted
        font.family: notice.theme.uiFontFamily
        font.pixelSize: 10
    }
}
