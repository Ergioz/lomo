// Shared segmented control for notch panels (Clock, Theme, Studio): a soft
// deep track with equal segments; the active segment is soft-accent with an
// accent label. Optional per-segment icons and a keyboard-focus index.
import QtQuick

Rectangle {
    id: control

    required property var theme
    // Segment labels, e.g. ["Dark", "Light"].
    required property var tabs
    // Optional NotchGlyph names, same order as `tabs`.
    property var icons: []
    property int currentIndex: 0
    // Segment showing the 1.5px keyboard-focus outline (-1 = none).
    property int focusedIndex: -1
    // Optional tint for the active segment (Paper filter uses its own colour).
    property color activeColor: theme.softAccent
    property color activeTextColor: theme.accent

    signal tabSelected(int index)

    height: 30
    radius: 6
    color: theme.controlFill(control)

    readonly property int gap: 3
    readonly property real segW: tabs.length > 0
        ? (width - 6 - gap * (tabs.length - 1)) / tabs.length : 0

    Row {
        anchors.fill: parent
        anchors.margins: 3
        spacing: control.gap

        Repeater {
            model: control.tabs
            delegate: Rectangle {
                id: seg
                required property string modelData
                required property int index
                readonly property bool active: control.currentIndex === index
                readonly property string iconName: index < control.icons.length ? String(control.icons[index]) : ""

                width: control.segW
                height: parent.height
                radius: 4
                color: active ? control.activeColor
                    // On a white track (a light section) the hover is `softDeep`.
                    : (segMouse.containsMouse || control.focusedIndex === index)
                        ? (theme.whiteInSection(control) ? theme.softDeep : theme.softHover)
                    : theme.softClear

                Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutQuad } }

                Rectangle {
                    visible: control.focusedIndex === index
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: 12
                    radius: 1
                    color: theme.accent
                }

                Row {
                    anchors.centerIn: parent
                    spacing: 4

                    NotchGlyph {
                        visible: seg.iconName !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        name: seg.iconName
                        color: seg.active ? control.activeTextColor : theme.fgMuted
                        size: NotchMetrics.iconSmall
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: seg.modelData
                        color: seg.active ? control.activeTextColor : theme.fgMuted
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontBody
                        font.weight: seg.active ? Font.Bold : Font.DemiBold
                    }
                }

                MouseArea {
                    id: segMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: control.tabSelected(seg.index)
                }
            }
        }
    }
}
