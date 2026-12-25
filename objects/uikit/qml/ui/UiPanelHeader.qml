// The decided notch panel header (entry `panel-header`) as a real component: 42 high, 26 items (UiIconButton for back/minimize, flat 2px accent line on active icon tab, no hairline borders or gradients).
import QtQuick

Item {
    id: header

    // A NotchTheme: the window chrome passes the system theme, the specimen the sample theme.
    property var theme
    property string title: ""
    property string subtitle: ""
    property bool showBack: false
    property bool showClose: true
    // Array of Material Symbols ligature names, e.g. ["tune", "show_chart", "power_settings_new"].
    property var tabIcons: []
    property var tabLabels: []
    property int currentIndex: 0

    signal backClicked()
    signal closeClicked()
    signal tabSelected(int index)

    implicitHeight: 42
    height: 42

    Row {
        id: leftRow
        anchors.left: parent.left
        anchors.right: header.showBack ? parent.right : rightRow.left
        anchors.rightMargin: header.showBack ? 0 : 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8

        UiIconButton {
            id: backBtn
            visible: header.showBack
            anchors.verticalCenter: parent.verticalCenter
            theme: header.theme
            icon: "chevron_left"
            label: "Back"
            onClicked: header.backClicked()
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, parent.width - (backBtn.visible ? backBtn.width + leftRow.spacing : 0))

            Text {
                width: parent.width
                text: header.title
                color: header.theme.fg
                font.family: header.theme.uiFontFamily
                font.pixelSize: 14
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Text {
                visible: header.subtitle !== ""
                width: parent.width
                text: header.subtitle
                color: header.theme.fgMuted
                font.family: header.theme.uiFontFamily
                font.pixelSize: 10
                font.weight: Font.Medium
                elide: Text.ElideRight
            }
        }
    }

    Row {
        id: rightRow
        visible: !header.showBack
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6

            Repeater {
                model: header.tabIcons
                Rectangle {
                    id: tabBtn
                    required property var modelData
                    required property int index
                    readonly property bool active: index === header.currentIndex
                    readonly property string tabLabel: (header.tabLabels && index < header.tabLabels.length && header.tabLabels[index]) ? String(header.tabLabels[index]) : ""

                    width: 26
                    height: 26
                    radius: 6
                    color: active ? header.theme.softHover
                        : tabMouse.containsMouse ? header.theme.softHover
                        : "transparent"
                    scale: tabMouse.pressed ? 0.98 : 1.0
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                    Rectangle {
                        anchors.fill: parent
                        radius: 6
                        visible: tabMouse.pressed
                        color: Qt.rgba(header.theme.fg.r, header.theme.fg.g, header.theme.fg.b, 0.10)
                    }

                    UiIcon {
                        anchors.centerIn: parent
                        theme: header.theme
                        name: String(tabBtn.modelData)
                        size: 16
                        color: tabBtn.active ? header.theme.accent : header.theme.fgMuted
                    }

                    Rectangle {
                        visible: tabBtn.active || tabMouse.containsMouse
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: 16
                        height: tabBtn.active ? 2 : 1
                        radius: height / 2
                        color: header.theme.accent
                    }

                    MouseArea {
                        id: tabMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: header.tabSelected(tabBtn.index)
                    }

                    // Tooltip (entry `tooltip`): 500 ms delay on pointer hover.
                    property bool tipShown: false
                    readonly property bool wantTip: tabMouse.containsMouse && tabLabel !== ""
                    onWantTipChanged: {
                        tabTipWait.stop();
                        if (!wantTip) tipShown = false;
                        else tabTipWait.start();
                    }
                    Timer {
                        id: tabTipWait
                        interval: 500
                        onTriggered: tabBtn.tipShown = tabBtn.wantTip
                    }
                    UiTooltip {
                        theme: header.theme
                        shown: tabBtn.tipShown && tabBtn.wantTip
                        label: tabBtn.tabLabel
                        anchorX: 0
                        anchorY: 0
                        anchorW: tabBtn.width
                        anchorH: tabBtn.height
                    }
                }
            }
        }

        UiIconButton {
            visible: header.showClose
            anchors.verticalCenter: parent.verticalCenter
            theme: header.theme
            icon: "keyboard_arrow_up"
            label: "Minimize"
            onClicked: header.closeClicked()
        }
    }
}
