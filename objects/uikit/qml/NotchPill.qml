// Small labelled pill shared by notch panels and sub-views: migrated to the decided `UiButton` rules (entry `button`).
// Keeps the existing NotchPill API (label, icon, active, danger, success, focused, enabledBtn, compact, inCard).
import QtQuick

Rectangle {
    id: mp

    required property var theme
    property string label: ""
    property string icon: ""
    property bool active: false
    property bool danger: false
    property bool success: false
    property bool focused: false
    property bool enabledBtn: true
    property bool compact: false
    property bool inCard: false

    signal clicked()

    readonly property bool hot: enabledBtn && (focused || mpMouse.containsMouse)

    width: mpRow.implicitWidth + (icon !== "" && label !== "" ? 14 : 16)
    height: compact ? 22 : 26
    radius: 6
    opacity: enabledBtn ? 1.0 : 0.5
    scale: (mpMouse.pressed && enabledBtn) ? 0.98 : 1.0
    color: danger && active ? theme.softDanger
        : success ? theme.softSuccess
        : active ? theme.softAccent
        : hot ? theme.softHover
        : (inCard ? theme.softDeep : theme.softCard)

    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
    Behavior on color { ColorAnimation { duration: 130 } }

    Rectangle {
        anchors.fill: parent
        radius: 6
        visible: mpMouse.pressed && mp.enabledBtn
        color: Qt.rgba(mp.theme.fg.r, mp.theme.fg.g, mp.theme.fg.b, 0.10)
    }

    Row {
        id: mpRow
        anchors.centerIn: parent
        spacing: 4

        NotchGlyph {
            visible: mp.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: mp.icon
            size: 16
            color: mp.danger ? theme.danger
                : mp.success ? theme.success
                : mp.active ? theme.accent
                : theme.fg
        }

        Text {
            visible: mp.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: mp.label
            color: mp.danger ? theme.danger
                : mp.success ? theme.success
                : mp.active ? theme.accent
                : theme.fg
            font.family: theme.uiFontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        id: mpMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: mp.enabledBtn
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: mp.clicked()
    }
}
