// The decided icon action bar (entry `icon-bar`) as a real component: 38px flat `softDeep` track (r6), 32px segments (r4, gap 3), 20px `UiIcon`s, `UiSegmented` tone states, 0.5 unavailable opacity, 0.98 + 10% fg pressed state.
import QtQuick

Rectangle {
    id: bar

    required property var theme
    property var items: []          // [{ icon, toggled?, available?, highlight?, badge?, label?, keys? }]
    property int focusedIndex: -1
    property real segmentWidth: 44

    signal activated(int index)

    readonly property int gap: 3
    property int tipIndex: -1
    property bool tipOpen: false

    Timer {
        id: tipTimer
        interval: 500
        onTriggered: if (bar.tipIndex >= 0) bar.tipOpen = true
    }

    implicitWidth: items.length * segmentWidth + Math.max(0, items.length - 1) * gap + 6
    implicitHeight: 38
    width: implicitWidth
    height: 38
    radius: 6
    color: theme.controlFill(bar)

    Row {
        anchors.fill: parent
        anchors.margins: 3
        spacing: bar.gap

        Repeater {
            model: bar.items
            delegate: Rectangle {
                id: seg
                required property var modelData
                required property int index
                readonly property bool isToggled: !!modelData.toggled
                readonly property bool isHighlight: !!modelData.highlight
                readonly property bool isAvailable: modelData.available === undefined ? true : !!modelData.available
                readonly property bool isFocused: bar.focusedIndex === index
                readonly property bool isCurrent: isFocused || segMouse.containsMouse

                width: bar.segmentWidth
                height: parent.height
                radius: 4
                opacity: isAvailable ? 1.0 : 0.5
                scale: isAvailable && segMouse.pressed ? 0.98 : 1.0
                color: isHighlight ? (isCurrent ? bar.theme.softAccentFill : bar.theme.softAccent)
                     : (isCurrent ? bar.theme.hoverFill(bar) : "transparent")

                Behavior on color { ColorAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                // Pressed 10% fg overlay (entry `interaction-states`).
                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    visible: seg.isAvailable && segMouse.pressed
                    color: bar.theme.fg
                    opacity: 0.1
                }

                // Keyboard focus bar (entry `interaction-states`).
                Rectangle {
                    visible: seg.isFocused
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: Math.min(20, Math.max(12, Math.round(parent.height * 0.48)))
                    radius: 1
                    color: bar.theme.accent
                }

                UiIcon {
                    anchors.centerIn: parent
                    theme: bar.theme
                    name: String(seg.modelData.icon)
                    size: 20
                    color: seg.isHighlight || seg.isToggled ? bar.theme.accent : bar.theme.fg
                }

                Text {
                    visible: seg.modelData.badge !== undefined && seg.modelData.badge !== ""
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 3
                    text: seg.modelData.badge !== undefined ? seg.modelData.badge : ""
                    color: bar.theme.accent
                    font.family: bar.theme.uiFontFamily
                    font.pixelSize: 9
                    font.weight: Font.Bold
                }

                MouseArea {
                    id: segMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: seg.isAvailable
                    cursorShape: Qt.PointingHandCursor
                    onEntered: {
                        if (seg.isAvailable && seg.modelData.label) {
                            bar.tipIndex = seg.index;
                            bar.tipOpen = false;
                            tipTimer.restart();
                        }
                    }
                    onExited: {
                        if (bar.tipIndex === seg.index) {
                            tipTimer.stop();
                            bar.tipIndex = -1;
                            bar.tipOpen = false;
                        }
                    }
                    onClicked: {
                        tipTimer.stop();
                        bar.tipOpen = false;
                        bar.activated(seg.index);
                    }
                }
            }
        }
    }

    UiTooltip {
        readonly property var tipItem: bar.tipIndex >= 0 && bar.tipIndex < bar.items.length
            ? bar.items[bar.tipIndex] : null
        theme: bar.theme
        label: tipItem && tipItem.label ? String(tipItem.label) : ""
        keys: tipItem && tipItem.keys ? String(tipItem.keys) : ""
        shown: bar.tipOpen && tipItem !== null && label !== ""
        anchorX: 3 + Math.max(0, bar.tipIndex) * (bar.segmentWidth + bar.gap)
        anchorY: 3
        anchorW: bar.segmentWidth
        anchorH: 32
        prefer: "above"
        gap: 6
    }
}
