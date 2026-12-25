// Reusable slim slider for Control Center (Volume, Microphone, Brightness).
// Left: clickable 26x26 soft-deep icon button (mute toggle when `canMute`).
// Right: label + optional clickable device detail link, tabular percentage
// readout, 6px gradient track, and circular thumb.
import QtQuick

Item {
    id: slider

    required property var theme
    property string icon: ""
    property string label: ""
    property string detailText: ""
    property bool detailClickable: false
    property real value: 0
    property bool muted: false
    property bool canMute: false
    property bool highlighted: false

    signal valueEdited(real newValue)
    signal iconClicked()
    signal detailClicked()

    height: 28

    readonly property real clamped: Math.min(1, Math.max(0, value))

    // Subtle keyboard-focus indicator bar on the left edge
    Rectangle {
        visible: slider.highlighted
        anchors.left: parent.left
        anchors.leftMargin: -7
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 14
        radius: 1
        color: theme.accent
    }

    // Left icon well
    Rectangle {
        id: iconBtn
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26
        radius: 6
        color: slider.muted ? theme.softDanger
            : iconMouse.containsMouse && slider.canMute ? theme.softHover
            : theme.softDeep

        NotchGlyph {
            anchors.centerIn: parent
            name: slider.icon
            color: slider.muted ? theme.danger : theme.fg
            size: 14
        }

        MouseArea {
            id: iconMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: slider.canMute
            cursorShape: slider.canMute ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: slider.iconClicked()
        }
    }

    // Right column: label row + slim track
    Item {
        anchors.left: iconBtn.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        Item {
            id: labelRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 14

            Row {
                anchors.left: parent.left
                anchors.right: pctText.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Text {
                    id: mainLabel
                    anchors.verticalCenter: parent.verticalCenter
                    text: slider.label
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    font.weight: Font.DemiBold
                }

                Text {
                    visible: slider.detailText !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: "·"
                    color: theme.fgMuted
                    font.family: theme.uiFontFamily
                    font.pixelSize: NotchMetrics.fontCaption
                    font.weight: Font.DemiBold
                }

                Item {
                    visible: slider.detailText !== ""
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(
                        detailLabel.implicitWidth + (slider.detailClickable ? detailChevron.width + 1 : 0),
                        Math.max(20, labelRow.width - mainLabel.implicitWidth - pctText.implicitWidth - 20)
                    )
                    height: 14

                    Text {
                        id: detailLabel
                        anchors.left: parent.left
                        anchors.right: slider.detailClickable ? detailChevron.left : parent.right
                        anchors.rightMargin: slider.detailClickable ? 1 : 0
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        verticalAlignment: Text.AlignVCenter
                        text: slider.detailText
                        color: detailMouse.containsMouse ? theme.fg : theme.accent
                        font.family: theme.uiFontFamily
                        font.pixelSize: NotchMetrics.fontCaption
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }

                    NotchGlyph {
                        id: detailChevron
                        visible: slider.detailClickable
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        name: "chevron_right"
                        size: 12
                        color: detailMouse.containsMouse ? theme.fg : theme.accent
                        opacity: (detailMouse.containsMouse || slider.highlighted) ? 1.0 : 0.55
                        Behavior on opacity { NumberAnimation { duration: 130 } }
                    }

                    MouseArea {
                        id: detailMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: slider.detailClickable
                        cursorShape: slider.detailClickable ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: slider.detailClicked()
                    }
                }
            }

            Text {
                id: pctText
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: slider.muted ? "Muted" : Math.round(slider.clamped * 100) + "%"
                color: slider.muted ? theme.danger : theme.fg
                font.family: theme.uiFontFamily
                font.pixelSize: NotchMetrics.fontCaption
                font.weight: Font.DemiBold
                font.features: ({ "tnum": 1 })
            }
        }

        // Slim 6px track + circular thumb
        Item {
            id: trackHit
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            // Taller hit area than the 6px track: extends 4px below the slider.
            anchors.bottomMargin: -4
            height: 18

            Rectangle {
                id: trackBg
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: -2
                height: 6
                radius: 3
                color: theme.softTrack

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: slider.muted ? 0 : parent.width * slider.clamped
                    radius: 3
                    color: theme.accent
                }
            }

            Rectangle {
                id: thumb
                visible: !slider.muted
                width: 12
                height: 12
                radius: 6
                color: theme.knob
                // A white knob vanishes on the pale light-mode track: ring it.
                border.width: theme.isLight ? 1 : 0
                border.color: theme.withAlpha(theme.fg, 0.4)
                anchors.verticalCenter: trackBg.verticalCenter
                x: Math.min(
                    Math.max(0, trackBg.width - width),
                    Math.max(0, trackBg.width * slider.clamped - width / 2)
                )
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                function apply(mx) {
                    slider.valueEdited(Math.min(1, Math.max(0, mx / Math.max(1, trackBg.width))));
                }
                onPressed: mouse => apply(mouse.x)
                onPositionChanged: mouse => {
                    if (pressed) apply(mouse.x);
                }
            }
        }
    }
}
