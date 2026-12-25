// Row of related icon actions inside one soft track (media transport, quick
// actions). Same family as NotchSegmentedControl, but each segment is an
// independent action: it can be toggled, unavailable, or the highlighted one.
//
// `items`: [{ icon, toggled?, available?, highlight?, badge?, glyph? }]
import QtQuick

Rectangle {
    id: bar

    required property var theme
    property var items: []
    // Segment showing the 1.5px keyboard-focus outline (-1 = none).
    property int focusedIndex: -1
    property real segmentWidth: 44

    signal activated(int index)

    readonly property int gap: 3

    implicitWidth: items.length * segmentWidth + Math.max(0, items.length - 1) * gap + 6
    implicitHeight: 38
    width: implicitWidth
    height: implicitHeight
    radius: 6
    color: theme.softDeep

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

                width: bar.segmentWidth
                height: parent.height
                radius: 4
                opacity: isAvailable ? 1.0 : 0.5
                scale: segMouse.pressed ? 0.98 : 1.0
                color: isHighlight ? ((segMouse.containsMouse || bar.focusedIndex === index) ? theme.softAccentFill : theme.softAccent)
                    : (segMouse.containsMouse || bar.focusedIndex === index) ? theme.softHover
                    : theme.softClear

                Behavior on color { ColorAnimation { duration: 140; easing.type: Easing.OutQuad } }
                Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                Rectangle {
                    visible: bar.focusedIndex === index
                    x: 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: 2
                    height: 14
                    radius: 1
                    color: theme.accent
                }

                NotchGlyph {
                    anchors.centerIn: parent
                    name: String(seg.modelData.icon)
                    color: seg.isHighlight || seg.isToggled ? theme.accent
                        : seg.modelData.glyph !== undefined && seg.modelData.glyph < 17 ? theme.fgMuted
                        : theme.fg
                    size: seg.modelData.glyph !== undefined ? seg.modelData.glyph : (seg.isHighlight ? NotchMetrics.iconBarActive : NotchMetrics.iconBar)
                }

                Text {
                    visible: seg.modelData.badge !== undefined && seg.modelData.badge !== ""
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 2
                    text: seg.modelData.badge !== undefined ? seg.modelData.badge : ""
                    color: theme.accent
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontMicro
                    font.weight: Font.Bold
                }

                MouseArea {
                    id: segMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: seg.isAvailable
                    cursorShape: Qt.PointingHandCursor
                    onClicked: bar.activated(seg.index)
                }
            }
        }
    }
}
