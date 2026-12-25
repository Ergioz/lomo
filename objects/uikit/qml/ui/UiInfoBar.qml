// The decided info bar (entry `info-bar`) as a real component: a neutral `softCard` strip (38 high, radius 12, padding 6/8), leading 16px toned icon, 11px message, and an optional trailing `UiButton`. Adopted 2026-12-23 (option A).
import QtQuick

Rectangle {
    id: bar

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string icon: "info"
    property string message: ""
    // "neutral" | "accent" | "success" | "warning" | "danger"
    property string tone: "neutral"
    property string actionText: ""
    property bool actionDanger: false
    signal actionClicked()

    readonly property color toneColor: tone === "danger" ? theme.danger
        : tone === "warning" ? theme.warning
        : tone === "success" ? theme.success
        : tone === "accent" ? theme.accent
        : theme.fgMuted

    implicitWidth: 264
    implicitHeight: 38
    radius: 12
    color: theme.softCard

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.right: actionBtn.visible ? actionBtn.left : parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        UiIcon {
            anchors.verticalCenter: parent.verticalCenter
            theme: bar.theme
            name: bar.icon
            size: 16
            color: bar.toneColor
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - 24)
            elide: Text.ElideRight
            text: bar.message
            color: bar.theme.fg
            font.family: bar.theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.Medium
        }
    }

    UiButton {
        id: actionBtn
        visible: bar.actionText !== ""
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        theme: bar.theme
        text: bar.actionText
        danger: bar.actionDanger
        onClicked: bar.actionClicked()
    }
}
